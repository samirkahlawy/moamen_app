import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

enum AzkarAudioState { stopped, loading, playing, paused }

class AzkarAudioService extends ChangeNotifier {
  static final AzkarAudioService instance = AzkarAudioService._internal();

  AzkarAudioService._internal() {
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed) {
        _currentState = AzkarAudioState.stopped;
        _currentDhikrText = null;
        notifyListeners();
      } else if (state == PlayerState.paused) {
        _currentState = AzkarAudioState.paused;
        notifyListeners();
      } else if (state == PlayerState.playing) {
        _currentState = AzkarAudioState.playing;
        notifyListeners();
      }
    });
  }

  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _currentDhikrText;
  AzkarAudioState _currentState = AzkarAudioState.stopped;

  String? get currentDhikrText => _currentDhikrText;
  AzkarAudioState get currentState => _currentState;

  bool isDhikrPlaying(String text) =>
      _currentDhikrText == text && _currentState == AzkarAudioState.playing;

  bool isDhikrLoading(String text) =>
      _currentDhikrText == text && _currentState == AzkarAudioState.loading;

  bool isDhikrActive(String text) => _currentDhikrText == text;

  String _getFileName(String text) {
    final clean = text.replaceAll(RegExp(r'[^\w\u0600-\u06FF]'), '');
    final hash = text.hashCode.abs();
    final prefix = clean.length > 15 ? clean.substring(0, 15) : clean;
    return 'azkar_${prefix}_$hash.mp3';
  }

  Future<File?> _getCachedOrDownloadedFile(String text) async {
    final fileName = _getFileName(text);
    final tempDir = await getTemporaryDirectory();
    final cachedFile = File('${tempDir.path}/$fileName');
    if (await cachedFile.exists()) {
      return cachedFile;
    }

    final docsDir = await getApplicationDocumentsDirectory();

    // مكان التحميل الفعلي (downloadAudio): Documents/AzkarAudio/
    final downloadedFile = File('${docsDir.path}/AzkarAudio/$fileName');
    if (await downloadedFile.exists()) {
      return downloadedFile;
    }

    // مكان أقدم: الملف كان بيتحفظ مباشرة في Documents/، بنقبل الموجود منه
    // عشان الملفات القديمة على الجهاز تفضل شغالة.
    final legacyFile = File('${docsDir.path}/$fileName');
    if (await legacyFile.exists()) {
      return legacyFile;
    }

    return null;
  }

  List<String> _splitTextIntoChunks(String text, {int maxChunkSize = 140}) {
    final chunks = <String>[];
    final sentences = text.split(RegExp(r'(?<=[.،؛\n])\s*'));

    String currentChunk = '';
    for (final sentence in sentences) {
      final trimmed = sentence.trim();
      if (trimmed.isEmpty) continue;

      if ('$currentChunk $trimmed'.trim().length <= maxChunkSize) {
        currentChunk = currentChunk.isEmpty ? trimmed : '$currentChunk $trimmed';
      } else {
        if (currentChunk.isNotEmpty) {
          chunks.add(currentChunk.trim());
        }
        if (trimmed.length > maxChunkSize) {
          final words = trimmed.split(' ');
          String wordChunk = '';
          for (final word in words) {
            if ('$wordChunk $word'.trim().length <= maxChunkSize) {
              wordChunk = wordChunk.isEmpty ? word : '$wordChunk $word';
            } else {
              if (wordChunk.isNotEmpty) chunks.add(wordChunk.trim());
              wordChunk = word;
            }
          }
          currentChunk = wordChunk.trim();
        } else {
          currentChunk = trimmed;
        }
      }
    }
    if (currentChunk.isNotEmpty) {
      chunks.add(currentChunk.trim());
    }
    return chunks;
  }

  Future<File?> getOrFetchAudioFile(String text) async {
    final existing = await _getCachedOrDownloadedFile(text);
    if (existing != null) return existing;

    try {
      final chunks = _splitTextIntoChunks(text);
      final builder = BytesBuilder();

      for (final chunk in chunks) {
        final url = Uri.parse(
          'https://translate.google.com/translate_tts?ie=UTF-8&q=${Uri.encodeComponent(chunk)}&tl=ar&client=tw-ob',
        );
        final response = await http.get(
          url,
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
          },
        );
        if (response.statusCode == 200) {
          builder.add(response.bodyBytes);
        } else {
          return null;
        }
      }

      final bytes = builder.takeBytes();
      if (bytes.isEmpty) return null;

      final fileName = _getFileName(text);
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(bytes);
      return file;
    } catch (e) {
      debugPrint('Error fetching azkar audio: $e');
      return null;
    }
  }

  Future<void> togglePlay(String text) async {
    if (_currentDhikrText == text) {
      if (_currentState == AzkarAudioState.playing) {
        await _audioPlayer.pause();
        _currentState = AzkarAudioState.paused;
        notifyListeners();
        return;
      } else if (_currentState == AzkarAudioState.paused) {
        await _audioPlayer.resume();
        _currentState = AzkarAudioState.playing;
        notifyListeners();
        return;
      }
    }

    await stop();

    _currentDhikrText = text;
    _currentState = AzkarAudioState.loading;
    notifyListeners();

    final file = await getOrFetchAudioFile(text);
    if (file == null) {
      _currentState = AzkarAudioState.stopped;
      _currentDhikrText = null;
      notifyListeners();
      return;
    }

    try {
      await _audioPlayer.play(DeviceFileSource(file.path));
      _currentState = AzkarAudioState.playing;
      notifyListeners();
    } catch (e) {
      debugPrint('Error playing azkar audio file: $e');
      _currentState = AzkarAudioState.stopped;
      _currentDhikrText = null;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    await _audioPlayer.stop();
    _currentState = AzkarAudioState.stopped;
    _currentDhikrText = null;
    notifyListeners();
  }

  Future<String?> downloadAudio(String text, String? categoryTitle) async {
    try {
      final file = await getOrFetchAudioFile(text);
      if (file == null) return null;

      final docsDir = await getApplicationDocumentsDirectory();
      final azkarFolder = Directory('${docsDir.path}/AzkarAudio');
      if (!await azkarFolder.exists()) {
        await azkarFolder.create(recursive: true);
      }

      final fileName = _getFileName(text);
      final targetFile = File('${azkarFolder.path}/$fileName');
      await file.copy(targetFile.path);

      return targetFile.path;
    } catch (e) {
      debugPrint('Error downloading azkar audio: $e');
      return null;
    }
  }

  Future<bool> isAudioDownloaded(String text) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final fileName = _getFileName(text);
    final file = File('${docsDir.path}/AzkarAudio/$fileName');
    return await file.exists();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}
