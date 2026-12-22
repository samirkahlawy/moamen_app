import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

typedef BookDownloadProgress = void Function(int received, int? total);

class BookContentItem {
  final String id, title, category, version, file, sha256, downloadUrl;
  final int sizeBytes;
  const BookContentItem({required this.id, required this.title, required this.category, required this.version, required this.file, required this.sizeBytes, required this.sha256, required this.downloadUrl});
  factory BookContentItem.fromJson(Map<String, dynamic> json) => BookContentItem(
    id: json['id'] as String,
    title: json['title'] as String? ?? json['id'] as String,
    category: json['category'] as String? ?? 'hadith',
    version: json['version'] as String? ?? '1.0.0',
    file: json['file'] as String,
    sizeBytes: (json['size_bytes'] as num?)?.toInt() ?? 0,
    sha256: (json['sha256'] as String).toLowerCase(),
    downloadUrl: json['download_url'] as String,
  );
}

class BookContentService {
  BookContentService._();
  static final BookContentService instance = BookContentService._();
  static const String _latestReleaseApi = 'https://api.github.com/repos/samirkahlawy/moamen_app/releases?per_page=20';
  final http.Client _client = http.Client();
  List<BookContentItem>? _catalogCache;

  Future<List<BookContentItem>> loadCatalog({bool refresh = false}) async {
    if (!refresh && _catalogCache != null) return _catalogCache!;
    final response = await _client.get(Uri.parse(_latestReleaseApi), headers: const {'Accept': 'application/vnd.github+json'});
    if (response.statusCode != 200) throw HttpException('تعذر تحميل قائمة الكتب (${response.statusCode})');
    final releases = jsonDecode(response.body) as List<dynamic>;
    Map<String, dynamic>? catalogAsset;
    for (final rawRelease in releases) {
      final release = rawRelease as Map<String, dynamic>;
      final tag = release['tag_name'] as String? ?? '';
      if (!tag.startsWith('content-v')) continue;
      final assets = (release['assets'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
      for (final asset in assets) {
        if (asset['name'] == 'catalog.json') {
          catalogAsset = asset;
          break;
        }
      }
      if (catalogAsset != null) break;
    }
    if (catalogAsset == null) throw const FormatException('ملف catalog.json غير موجود في إصدارات المحتوى');
    final catalogResponse = await _client.get(Uri.parse(catalogAsset['browser_download_url'] as String));
    if (catalogResponse.statusCode != 200) throw HttpException('تعذر تحميل فهرس الكتب');
    final decoded = jsonDecode(catalogResponse.body) as Map<String, dynamic>;
    final entries = decoded['books'] as List<dynamic>? ?? const [];
    _catalogCache = entries.map((entry) => BookContentItem.fromJson(entry as Map<String, dynamic>)).toList(growable: false);
    return _catalogCache!;
  }

  Future<Directory> _contentDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory('${documents.path}/book_content');
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }

  Future<File> _jsonFile(String id) async {
    final directory = await _contentDirectory();
    return File('${directory.path}/$id.json');
  }

  Future<bool> isDownloaded(String id) async => (await _jsonFile(id)).exists();

  Future<File?> localFileForAssetPath(String assetPath) async {
    final id = assetPath.split('/').last.replaceFirst(RegExp(r'\.json$'), '');
    final file = await _jsonFile(id);
    return await file.exists() ? file : null;
  }

  Future<String> readHadithJson(String assetPath) async {
    final file = await localFileForAssetPath(assetPath);
    if (file == null) throw StateError('هذا الكتاب غير محمّل. افتح إدارة التنزيلات أولاً.');
    return file.readAsString();
  }

  Future<String> readBookJson(String id) async {
    final file = await _jsonFile(id);
    if (!await file.exists()) throw StateError('كتاب البداية والنهاية غير محمّل بعد.');
    return file.readAsString();
  }

  Future<void> download(BookContentItem item, {BookDownloadProgress? onProgress}) async {
    final directory = await _contentDirectory();
    final zipFile = File('${directory.path}/${item.id}.zip.part');
    final jsonFile = await _jsonFile(item.id);
    final jsonTemp = File('${directory.path}/${item.id}.json.part');
    try {
      final response = await _client.send(http.Request('GET', Uri.parse(item.downloadUrl)));
      if (response.statusCode != 200) throw HttpException('فشل تنزيل الكتاب (${response.statusCode})');
      final sink = zipFile.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(received, item.sizeBytes > 0 ? item.sizeBytes : response.contentLength);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      final zipBytes = await zipFile.readAsBytes();
      final actualHash = sha256.convert(zipBytes).toString().toLowerCase();
      if (actualHash != item.sha256) throw const FormatException('فشل التحقق من سلامة الملف (SHA-256)');
      final archive = ZipDecoder().decodeBytes(zipBytes);
      final expectedName = '${item.id}.json';
      ArchiveFile? entry;
      for (final file in archive.files) {
        if (file.isFile && file.name.split('/').last == expectedName) { entry = file; break; }
      }
      if (entry == null) throw FormatException('ملف البيانات $expectedName غير موجود داخل الحزمة');
      final content = entry.content;
      if (content is! List<int>) throw const FormatException('صيغة ملف الكتاب غير صالحة');
      final jsonText = utf8.decode(content);
      final parsed = jsonDecode(jsonText);
      if (parsed is! List && parsed is! Map<String, dynamic>) throw const FormatException('محتوى الكتاب غير صالح');
      await jsonTemp.writeAsString(jsonText, flush: true);
      final backupFile = File('${directory.path}/${item.id}.json.backup');
      if (await backupFile.exists()) await backupFile.delete();
      final hadPreviousFile = await jsonFile.exists();
      if (hadPreviousFile) await jsonFile.rename(backupFile.path);
      try {
        await jsonTemp.rename(jsonFile.path);
        if (await backupFile.exists()) await backupFile.delete();
      } catch (_) {
        if (hadPreviousFile && await backupFile.exists() && !await jsonFile.exists()) {
          await backupFile.rename(jsonFile.path);
        }
        rethrow;
      }
      onProgress?.call(item.sizeBytes, item.sizeBytes);
    } catch (_) {
      if (await jsonTemp.exists()) await jsonTemp.delete();
      rethrow;
    } finally {
      if (await zipFile.exists()) await zipFile.delete();
    }
  }

  Future<void> delete(String id) async {
    final file = await _jsonFile(id);
    if (await file.exists()) await file.delete();
  }
}
