import 'package:flutter/material.dart';
import 'package:moamen_app/app_theme.dart';
import 'book_content_service.dart';
import 'hadith_repository.dart';
import 'unified_search_screen.dart';

class BookDownloadsScreen extends StatefulWidget {
  const BookDownloadsScreen({super.key});
  @override
  State<BookDownloadsScreen> createState() => _BookDownloadsScreenState();
}

class _BookDownloadsScreenState extends State<BookDownloadsScreen> {
  late Future<List<BookContentItem>> _catalogFuture;
  final Map<String, double> _progress = {};
  final Set<String> _busy = {}, _downloaded = {};
  final Map<String, String> _errors = {};

  static const Map<String, String> _arabicTitles = {
    'bukhari': 'صحيح البخاري',
    'muslim': 'صحيح مسلم',
    'abudawud': 'سنن أبي داود',
    'tirmidhi': 'سنن الترمذي',
    'nasai': 'سنن النسائي',
    'ibnmajah': 'سنن ابن ماجه',
    'ahmed': 'مسند أحمد',
    'malik': 'موطأ مالك',
    'darimi': 'سنن الدارمي',
    'aladab_almufrad': 'الأدب المفرد',
    'bulugh_almaram': 'بلوغ المرام',
    'mishkat_almasabih': 'مشكاة المصابيح',
    'riyad_assalihin': 'رياض الصالحين',
    'shamail_muhammadiyah': 'الشمائل المحمدية',
    'nawawi40': 'الأربعون النووية',
    'qudsi40': 'الأربعون القدسية',
    'shahwaliullah40': 'أربعون ولي الله الدهلوي',
    'al_bidaya_wa_nihaya': 'البداية والنهاية',
  };

  @override
  void initState() {
    super.initState();
    _catalogFuture = _loadCatalog();
  }

  Future<List<BookContentItem>> _loadCatalog() async {
    final items = await BookContentService.instance.loadCatalog();
    for (final item in items) {
      if (await BookContentService.instance.isDownloaded(item.id))
        _downloaded.add(item.id);
    }
    return items;
  }

  Future<void> _download(BookContentItem item) async {
    setState(() {
      _busy.add(item.id);
      _errors.remove(item.id);
      _progress[item.id] = 0;
    });
    try {
      await BookContentService.instance.download(
        item,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(
            () => _progress[item.id] = total != null && total > 0
                ? (received / total).clamp(0.0, 1.0).toDouble()
                : 0.0,
          );
        },
      );
      HadithRepository.instance.clearCaches();
      UnifiedSearchScreen.invalidateHadithIndex();
      if (!mounted) return;
      setState(() {
        _downloaded.add(item.id);
        _progress[item.id] = 1;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تنزيل ${_arabicTitles[item.id] ?? item.title} بنجاح',
          ),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _errors[item.id] = error.toString());
    } finally {
      if (mounted) setState(() => _busy.remove(item.id));
    }
  }

  Future<void> _delete(BookContentItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الكتاب؟'),
        content: Text(
          'سيتم حذف نسخة ${_arabicTitles[item.id] ?? item.title} المحمّلة من الجهاز.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await BookContentService.instance.delete(item.id);
    HadithRepository.instance.clearCaches();
    UnifiedSearchScreen.invalidateHadithIndex();
    if (mounted) setState(() => _downloaded.remove(item.id));
  }

  String _formatSize(int bytes) => bytes >= 1024 * 1024
      ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(bytes / 1024).toStringAsFixed(0)} KB';

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      backgroundColor: AppScreenColors.background(context),
      appBar: AppBar(title: const Text('تنزيلات الكتب'), centerTitle: true),
      body: FutureBuilder<List<BookContentItem>>(
        future: _catalogFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done)
            return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 42),
                    const SizedBox(height: 12),
                    const Text(
                      'تعذر تحميل قائمة الكتب. تأكد من اتصال الإنترنت.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () =>
                          setState(() => _catalogFuture = _loadCatalog()),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }
          final items = snapshot.data ?? const <BookContentItem>[];
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index],
                  title = _arabicTitles[items[index].id] ?? items[index].title;
              final downloaded = _downloaded.contains(item.id),
                  busy = _busy.contains(item.id);
              final progress = _progress[item.id] ?? 0;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.menu_book_rounded,
                            color: Color(0xFF137A5F),
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_formatSize(item.sizeBytes)} • إصدار ${item.version}',
                                  style: TextStyle(
                                    color: AppScreenColors.muted(context),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            downloaded
                                ? Icons.check_circle_rounded
                                : Icons.cloud_download_outlined,
                            color: downloaded ? Colors.green : null,
                          ),
                        ],
                      ),
                      if (busy) ...[
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: progress > 0 ? progress : null,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${(progress * 100).round()}%',
                          textAlign: TextAlign.end,
                        ),
                      ],
                      if (_errors[item.id] != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _errors[item.id]!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      downloaded
                          ? OutlinedButton.icon(
                              onPressed: busy ? null : () => _delete(item),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('حذف من الجهاز'),
                            )
                          : FilledButton.icon(
                              onPressed: busy ? null : () => _download(item),
                              icon: const Icon(Icons.download_rounded),
                              label: Text(busy ? 'جارٍ التنزيل...' : 'تنزيل'),
                            ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
