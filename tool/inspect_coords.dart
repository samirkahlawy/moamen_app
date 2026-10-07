import 'dart:convert';
import 'dart:io';

void main() {
  for (int p = 1; p <= 24; p++) {
    final file = File('assets/data/coords/page-${p.toString().padLeft(3, '0')}.json');
    if (!file.existsSync()) {
      print('Page $p: NOT FOUND');
      continue;
    }
    final content = file.readAsStringSync();
    final decoded = json.decode(content);
    final coords = decoded['coords'] as Map<String, dynamic>;
    final keys = coords.keys.toList();
    if (keys.isEmpty) {
      print('Page $p: empty coords');
      continue;
    }
    final firstKey = keys.first;
    final firstVal = coords[firstKey]['h'];
    final yList = keys.map((k) => coords[k]['h']['y'] as num).toList();
    //final hList = keys.map((k) => coords[k]['h']['h'] as num).toList();
    final minY = yList.reduce((a, b) => a < b ? a : b);
    final maxY = yList.reduce((a, b) => a > b ? a : b);
    print('Page $p: keys=${keys.length}, minY=$minY, maxY=$maxY, firstKey=$firstKey, firstVal=$firstVal');
  }
}
