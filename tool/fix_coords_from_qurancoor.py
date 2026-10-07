#!/usr/bin/env python3
"""Generate precise ayah line-segment coords from qurancoor + per-page image bands.

Output: assets/data/coords/page-XXX.json
  key = sura:ayah:segmentIndex
  value = {"h": {"x","y","w","h"}} in 1024x1656 image pixels

Each polygon runs from the start of the ayah (on that line) through the
ayah-number marker. Y positions come from detected text bands on the page
image so the last line is covered accurately.
"""

from __future__ import annotations

import argparse
import json
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageOps
from qurancoor import get_page

SRC_W, SRC_H = 900, 1437
DST_W, DST_H = 1024, 1656

# Fallback Madani grid calibrated from real page images (when band detect fails)
FALLBACK_LINE_Y = [26, 131, 239, 346, 453, 559, 667, 773, 881, 986, 1096, 1201, 1310, 1415, 1522]
FALLBACK_LINE_H = [78, 83, 81, 81, 81, 82, 81, 82, 81, 84, 80, 82, 80, 82, 83]

GRID_LEFT = 55
GRID_RIGHT = 970
MARKER_PAD = 72
BAND_PAD = 8  # vertical pad around detected ink band

COORDS_DIR = Path(__file__).resolve().parents[1] / "assets" / "data" / "coords"
IMAGES_DIR = Path(__file__).resolve().parents[1] / "assets" / "data" / "quran_images"


def scale_box(b: dict) -> dict:
    return {
        "x": round(b["x"] * DST_W / SRC_W),
        "y": round(b["y"] * DST_H / SRC_H),
        "w": round(b["w"] * DST_W / SRC_W),
        "h": round(b["h"] * DST_H / SRC_H),
    }


def detect_text_bands(page_num: int, min_h: int = 35) -> list[tuple[int, int]]:
    """Detect vertical text bands (top, bottom) from the page image."""
    img = np.array(Image.open(IMAGES_DIR / f"{page_num}.png").convert("L"))
    ink = (img < 200).sum(axis=1).astype(float)
    smooth = np.convolve(ink, np.ones(7) / 7, mode="same")
    thresh = max(15.0, float(np.percentile(smooth, 50)) * 0.35)

    bands: list[tuple[int, int]] = []
    in_band = False
    start = 0
    for y, v in enumerate(smooth):
        if v > thresh and not in_band:
            in_band = True
            start = y
        elif v <= thresh and in_band:
            in_band = False
            if y - start >= min_h:
                bands.append((start, y - 1))
    if in_band and len(smooth) - start >= min_h:
        bands.append((start, len(smooth) - 1))
    return bands


def cluster_page_lines(words: dict, line_tol: int = 28) -> list[list[tuple[str, dict]]]:
    items = [(k, scale_box(v["h"])) for k, v in words.items()]
    items.sort(key=lambda t: (t[1]["y"], -t[1]["x"]))

    lines: list[list[tuple[str, dict]]] = []
    for key, box in items:
        placed = False
        for line in lines:
            ref_y = sum(b["y"] for _, b in line) / len(line)
            if abs(ref_y - box["y"]) <= line_tol:
                line.append((key, box))
                placed = True
                break
        if not placed:
            lines.append([(key, box)])
    lines.sort(key=lambda ln: sum(b["y"] for _, b in ln) / len(ln))
    return lines


def merge_boxes(boxes: list[dict]) -> dict:
    xs = [b["x"] for b in boxes]
    rights = [b["x"] + b["w"] for b in boxes]
    return {
        "x": min(xs),
        "y": min(b["y"] for b in boxes),
        "w": max(rights) - min(xs),
        "h": max(b["y"] + b["h"] for b in boxes) - min(b["y"] for b in boxes),
    }


def snap_edge(value: int, target: int, max_delta: int = 55) -> int:
    if abs(value - target) <= max_delta:
        return target
    return value


def filter_ayah_bands(
    bands: list[tuple[int, int]], n_ayah_lines: int
) -> list[tuple[int, int]]:
    """Remove surah-header + basmala bands; keep only ayah text lines.

    Madani headers are tall decorative frames (~100-120px) and are always
    followed by a basmala. The last band on a page is never a header even
    if tall (short final ayah lines can merge with padding).
    """
    if len(bands) == n_ayah_lines:
        return bands

    header_min_h = 95
    kept: list[tuple[int, int]] = []
    i = 0
    while i < len(bands):
        top, bot = bands[i]
        height = bot - top + 1
        is_last = i == len(bands) - 1
        # Header = tall band with a following shorter band (basmala), not last
        if (
            height >= header_min_h
            and not is_last
            and (bands[i + 1][1] - bands[i + 1][0] + 1) < header_min_h
        ):
            i += 2  # skip header + basmala
            continue
        kept.append(bands[i])
        i += 1

    if len(kept) == n_ayah_lines:
        return kept

    if len(kept) > n_ayah_lines and len(kept) >= 2:
        # Keep first & last ayah bands; drop extras from the interior
        # (avoids shifting all lines down by truncating the top).
        need_drop = len(kept) - n_ayah_lines
        interior = list(range(1, len(kept) - 1))
        if len(interior) >= need_drop:
            drop_idxs = set(
                sorted(interior, key=lambda i: kept[i][1] - kept[i][0])[:need_drop]
            )
            return [b for i, b in enumerate(kept) if i not in drop_idxs]

    return kept if kept else bands


def _score_band_set(
    lines: list[list[tuple[str, dict]]], cands: list[tuple[int, int]]
) -> float:
    n = len(lines)
    q_ys = np.array(
        [sum(b["y"] for _, b in line) / len(line) for line in lines], dtype=float
    )
    if q_ys.max() > q_ys.min():
        q_norm = (q_ys - q_ys.min()) / (q_ys.max() - q_ys.min())
    else:
        q_norm = np.zeros(n)
    mids = np.array([(a + b) / 2 for a, b in cands], dtype=float)
    if mids.max() > mids.min():
        m_norm = (mids - mids.min()) / (mids.max() - mids.min())
    else:
        m_norm = np.zeros(n)
    return float(np.mean(np.abs(m_norm - q_norm)))


def _select_n_bands(
    lines: list[list[tuple[str, dict]]], bands: list[tuple[int, int]], n: int
) -> list[tuple[int, int]]:
    """Choose n bands from a longer list by relative Y spacing."""
    if len(bands) == n:
        return bands
    if len(bands) < n:
        return bands
    extra = len(bands) - n
    best = bands[extra:]  # default: drop from top
    best_score = _score_band_set(lines, best)
    for start in range(0, len(bands) - n + 1):
        cands = bands[:start] + bands[start + extra :]
        if len(cands) != n:
            continue
        sc = _score_band_set(lines, cands)
        if sc < best_score:
            best_score = sc
            best = cands
    return best


def match_bands_to_lines(
    lines: list[list[tuple[str, dict]]],
    bands: list[tuple[int, int]],
) -> list[tuple[int, int]]:
    """Pick one image band per qurancoor text line."""
    n = len(lines)
    if n == 0:
        return []

    ayah_bands = filter_ayah_bands(bands, n)
    if len(ayah_bands) == n:
        return ayah_bands

    if len(bands) == n:
        return bands

    # Prefer filtered bands when selecting a subset
    pool = ayah_bands if len(ayah_bands) >= n else bands
    if len(pool) > n:
        return _select_n_bands(lines, pool, n)

    return fallback_bands_for_lines(lines)


def fallback_bands_for_lines(
    lines: list[list[tuple[str, dict]]],
) -> list[tuple[int, int]]:
    n = len(lines)
    if n == 15:
        return [
            (FALLBACK_LINE_Y[i], FALLBACK_LINE_Y[i] + FALLBACK_LINE_H[i] - 1)
            for i in range(15)
        ]

    # Map by nearest fallback slot, unique
    preferred = []
    for line in lines:
        avg_y = sum(b["y"] for _, b in line) / len(line)
        # Convert rough scaled-y toward fallback space using ratio of last lines
        preferred.append(
            min(
                range(15),
                key=lambda i: abs(FALLBACK_LINE_Y[i] + FALLBACK_LINE_H[i] / 2 - avg_y * 0.95),
            )
        )

    used: set[int] = set()
    assigned: list[int] = []
    for i, pref in enumerate(preferred):
        remaining = n - i
        free = [g for g in range(15) if g not in used]
        candidates = [g for g in free if len([x for x in free if x >= g]) >= remaining]
        if not candidates:
            candidates = free
        best = min(candidates, key=lambda g: (abs(g - pref), g))
        assigned.append(best)
        used.add(best)

    return [
        (FALLBACK_LINE_Y[i], FALLBACK_LINE_Y[i] + FALLBACK_LINE_H[i] - 1)
        for i in assigned
    ]


def band_to_yh(band: tuple[int, int]) -> tuple[int, int]:
    top, bottom = band
    y = max(0, top - BAND_PAD)
    h = min(DST_H, bottom + BAND_PAD + 1) - y
    return y, max(1, h)


def segments_from_line(
    line_words: list[tuple[str, dict]], y: int, h: int
) -> list[tuple[int, int, dict]]:
    """Return (surah, ayah, box) segments for one line."""
    ordered = sorted(line_words, key=lambda t: -t[1]["x"])
    groups: list[tuple[int, int, list[dict]]] = []
    for key, box in ordered:
        s, a, _w = map(int, key.split(":"))
        if not groups or groups[-1][0] != s or groups[-1][1] != a:
            groups.append((s, a, [box]))
        else:
            groups[-1][2].append(box)

    spans_ltr: list[list] = []
    for s, a, boxes in groups:
        m = merge_boxes(boxes)
        spans_ltr.append([s, a, m["x"], m["x"] + m["w"]])
    spans_ltr.sort(key=lambda t: t[2])

    if len(spans_ltr) == 1:
        s, a, left, right = spans_ltr[0]
        # Always reserve room for the ayah marker to the left of the last word
        left = max(GRID_LEFT, left - MARKER_PAD)
        left = snap_edge(left, GRID_LEFT)
        right = snap_edge(right, GRID_RIGHT)
        return [(s, a, {"x": left, "y": y, "w": max(1, right - left), "h": h})]

    for i in range(len(spans_ltr) - 1):
        left_seg = spans_ltr[i]
        right_seg = spans_ltr[i + 1]
        gap_left = left_seg[3]
        gap_right = right_seg[2]
        if gap_right > gap_left:
            marker_left = max(gap_left, gap_right - MARKER_PAD)
            left_seg[3] = marker_left
            right_seg[2] = marker_left
        elif gap_right < gap_left:
            mid = (gap_left + gap_right) // 2
            left_seg[3] = mid
            right_seg[2] = mid

    min_w = 28
    if spans_ltr[0][2] > GRID_LEFT and spans_ltr[0][2] - GRID_LEFT <= 40:
        if spans_ltr[0][3] - GRID_LEFT >= min_w:
            spans_ltr[0][2] = GRID_LEFT
    elif spans_ltr[0][2] < GRID_LEFT:
        spans_ltr[0][2] = GRID_LEFT

    if spans_ltr[-1][3] < GRID_RIGHT and GRID_RIGHT - spans_ltr[-1][3] <= 55:
        spans_ltr[-1][3] = GRID_RIGHT
    elif spans_ltr[-1][3] > GRID_RIGHT:
        spans_ltr[-1][3] = GRID_RIGHT

    return [
        (s, a, {"x": int(left), "y": y, "w": max(1, int(right - left)), "h": h})
        for s, a, left, right in spans_ltr
    ]


def build_page(page_num: int) -> dict:
    words = get_page(page_num)
    if not words:
        raise RuntimeError(f"No qurancoor words for page {page_num}")

    lines = cluster_page_lines(words)
    bands = detect_text_bands(page_num)
    matched = match_bands_to_lines(lines, bands)

    ayah_seg_count: dict[tuple[int, int], int] = defaultdict(int)
    coords: dict[str, dict] = {}

    for line_words, band in zip(lines, matched):
        y, h = band_to_yh(band)
        for s, a, box in segments_from_line(line_words, y, h):
            ayah_seg_count[(s, a)] += 1
            seg_i = ayah_seg_count[(s, a)]
            coords[f"{s}:{a}:{seg_i}"] = {"h": box}

    ordered = dict(
        sorted(coords.items(), key=lambda kv: tuple(map(int, kv[0].split(":"))))
    )
    return {
        "page": page_num,
        "imageWidth": DST_W,
        "imageHeight": DST_H,
        "coordinateSpace": "image-pixels",
        "coords": ordered,
    }


def write_page(page_num: int) -> Path:
    data = build_page(page_num)
    path = COORDS_DIR / f"page-{page_num:03d}.json"
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return path


def overlay(page_num: int, out_path: Path, use_generated: bool = True) -> None:
    img = ImageOps.invert(
        Image.open(IMAGES_DIR / f"{page_num}.png").convert("RGB")
    ).convert("RGBA")
    overlay_img = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay_img)

    if use_generated:
        coords = build_page(page_num)["coords"]
    else:
        coords = json.loads(
            (COORDS_DIR / f"page-{page_num:03d}.json").read_text(encoding="utf-8")
        )["coords"]

    colors = [
        (220, 20, 60, 110),
        (34, 139, 34, 110),
        (30, 144, 255, 110),
        (255, 200, 0, 110),
        (255, 0, 255, 110),
        (0, 180, 180, 110),
        (255, 120, 0, 110),
        (120, 40, 220, 110),
    ]
    ayah_color: dict[str, tuple] = {}
    ci = 0
    for key, val in coords.items():
        ayah = ":".join(key.split(":")[:2])
        if ayah not in ayah_color:
            ayah_color[ayah] = colors[ci % len(colors)]
            ci += 1
        h = val["h"]
        draw.rectangle(
            [h["x"], h["y"], h["x"] + h["w"] - 1, h["y"] + h["h"] - 1],
            fill=ayah_color[ayah],
            outline=ayah_color[ayah][:3] + (255,),
        )

    out_path.parent.mkdir(parents=True, exist_ok=True)
    Image.alpha_composite(img, overlay_img).convert("RGB").save(out_path)
    print(f"Wrote overlay {out_path}")


def validate_last_line_coverage(pages: list[int] | None = None) -> None:
    pages = pages or list(range(3, 605))
    bad = []
    for p in pages:
        bands = detect_text_bands(p)
        if not bands:
            bad.append((p, "no bands"))
            continue
        last_band = bands[-1]
        coords = build_page(p)["coords"]
        last_poly_bot = max(v["h"]["y"] + v["h"]["h"] for v in coords.values())
        last_poly_top = max(
            (v["h"]["y"] for v in coords.values()),
            default=0,
        )
        # Find poly that covers last band mid
        mid = (last_band[0] + last_band[1]) // 2
        covers = any(
            v["h"]["y"] <= mid <= v["h"]["y"] + v["h"]["h"] for v in coords.values()
        )
        if not covers or last_poly_bot < last_band[1] - 5:
            bad.append(
                (
                    p,
                    f"band={last_band} poly_topmax≈{last_poly_top} poly_bot={last_poly_bot} covers={covers}",
                )
            )
    print(f"last-line issues: {len(bad)}")
    for item in bad[:25]:
        print(" ", item)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--from-page", type=int, default=3)
    parser.add_argument("--to-page", type=int, default=604)
    parser.add_argument("--overlay", type=int, nargs="+")
    parser.add_argument("--validate-last", action="store_true")
    args = parser.parse_args()

    if args.validate_last:
        validate_last_line_coverage()
        return

    if args.overlay:
        out_dir = Path("tool/coord_overlays")
        for p in args.overlay:
            overlay(p, out_dir / f"qa-{p:03d}.png", use_generated=True)
        return

    for p in range(args.from_page, args.to_page + 1):
        path = write_page(p)
        if p % 50 == 0 or p in (args.from_page, args.to_page):
            print(f"Wrote {path.name}")
    print(f"Done pages {args.from_page}-{args.to_page}")


if __name__ == "__main__":
    main()
