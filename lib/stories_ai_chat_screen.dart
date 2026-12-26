// =============================================================================
// stories_ai_chat_screen.dart - شات بوت لشرح محتوى كتاب البداية والنهاية
// =============================================================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:moamen_app/app_theme.dart';

import 'Colors.dart' as app_colors;

class StoriesAiChatScreen extends StatefulWidget {
  final String pageText;
  final String pageNumber;
  final String volumeTitle;
  final String? chapterTitle;
  final String footnote;

  const StoriesAiChatScreen({
    super.key,
    required this.pageText,
    required this.pageNumber,
    required this.volumeTitle,
    this.chapterTitle,
    this.footnote = '',
  });

  @override
  State<StoriesAiChatScreen> createState() => _StoriesAiChatScreenState();
}

class _StoriesAiChatScreenState extends State<StoriesAiChatScreen> {
  final _service = _StoriesAiService();
  final _messages = <_ChatMessage>[];
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  bool _isSending = false;
  bool _userScrolledUp = false;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final pos = _scrollController.position;
      // اليوزر سحب لفوق لو المسافة من الأسفل أكتر من 100 بكسل
      final distanceFromBottom = pos.maxScrollExtent - pos.pixels;
      _userScrolledUp = distanceFromBottom > 100;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sendToAi(
        'اشرح النص باللهجة المصرية باختصار واضح، ووضح أهم الأحداث والدروس المستفادة.',
        addUserBubble: false,
      );
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _service.dispose();
    super.dispose();
  }

  Future<void> _sendUserMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isSending) return;

    _textController.clear();
    await _sendToAi(text);
  }

  Future<void> _sendToAi(
    String userMessage, {
    bool addUserBubble = true,
  }) async {
    if (_isSending) return;

    final historyBeforeRequest = List<_ChatMessage>.of(_messages);

    setState(() {
      if (addUserBubble) {
        _messages.add(_ChatMessage.user(userMessage));
      }

      _messages.add(_ChatMessage.assistant(''));
      _isSending = true;
      // لما اليوزر يبعت رسالة جديدة، نرجع للـ auto-scroll
      _userScrolledUp = false;
    });

    _scrollToBottom();

    final assistantIndex = _messages.length - 1;
    final buffer = StringBuffer();

    try {
      await for (final chunk in _service.askStream(
        pageText: widget.pageText,
        pageNumber: widget.pageNumber,
        volumeTitle: widget.volumeTitle,
        chapterTitle: widget.chapterTitle,
        footnote: widget.footnote,
        history: historyBeforeRequest,
        userMessage: userMessage,
      )) {
        if (!mounted) return;
        if (chunk.isEmpty) continue;

        buffer.write(chunk);

        setState(() {
          _messages[assistantIndex] = _ChatMessage.assistant(buffer.toString());
        });

        _scrollToBottom();
      }

      if (!mounted) return;

      final finalText = buffer.toString().trim();

      if (finalText.isEmpty) {
        setState(() {
          _messages[assistantIndex] = _ChatMessage.assistant(
            'وصل رد من الخدمة، لكن من غير نص واضح. جرّب تسأل تاني.',
          );
        });
      } else {
        setState(() {
          _messages[assistantIndex] = _ChatMessage.assistant(finalText);
        });
      }
    } on _StoriesAiException catch (e) {
      if (!mounted) return;

      setState(() {
        _messages[assistantIndex] = _ChatMessage.assistant(e.message);
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _messages[assistantIndex] = _ChatMessage.assistant(
          'حصلت مشكلة في الاتصال بخدمة الذكاء الاصطناعي. جرّب تاني بعد شوية.',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom({bool force = false}) {
    // لو اليوزر سحب لفوق بيده، ما نجبروش ينزل تحت
    if (!force && _userScrolledUp) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppThemeColors.background(isDark),
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context),
              _PageHeader(
                volumeTitle: widget.volumeTitle,
                pageNumber: widget.pageNumber,
                chapterTitle: widget.chapterTitle,
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];

                    if (_isSending &&
                        index == _messages.length - 1 &&
                        !message.isUser &&
                        message.text.trim().isEmpty) {
                      return const _TypingBubble();
                    }

                    return _MessageBubble(message: message);
                  },
                ),
              ),
              _buildComposer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 52,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              splashRadius: 22,
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppThemeColors.text(isDark),
                size: 25,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 58),
            child: Text(
              'اشرحلي',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppThemeColors.text(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : _ChatColors.line;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: AppThemeColors.surface(isDark),
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _textController,
              enabled: !_isSending,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              style: TextStyle(
                color: AppThemeColors.text(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: 13,
                height: 1.45,
              ),
              decoration: InputDecoration(
                hintText: 'اسأل عن حدث، شخصية، أو درس مستفاد...',
                hintStyle: TextStyle(
                  color: AppThemeColors.muted(isDark),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 12.5,
                ),
                filled: true,
                fillColor: isDark
                    ? AppThemeColors.darkSurfaceAlt
                    : _ChatColors.field,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _ChatColors.gold),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 46,
            height: 46,
            child: FloatingActionButton(
              heroTag: 'sendStoriesAiMessage',
              elevation: 0,
              backgroundColor: _isSending ? _ChatColors.line : _ChatColors.fab,
              foregroundColor: Colors.white,
              shape: const CircleBorder(),
              onPressed: _isSending ? null : _sendUserMessage,
              child: const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  final String volumeTitle;
  final String pageNumber;
  final String? chapterTitle;

  const _PageHeader({
    required this.volumeTitle,
    required this.pageNumber,
    this.chapterTitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : _ChatColors.line;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppThemeColors.surface(isDark),
        boxShadow: [
          BoxShadow(
            color: AppThemeColors.shadow(isDark),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_stories_rounded,
                color: _ChatColors.gold,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$volumeTitle - صفحة $pageNumber',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppThemeColors.text(isDark),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 14,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
          if (chapterTitle != null && chapterTitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              chapterTitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppThemeColors.muted(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final _ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final assistantCard = isDark
        ? AppThemeColors.darkSurfaceAlt
        : _ChatColors.card;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : _ChatColors.line;

    return Align(
      alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isUser ? _ChatColors.primary : assistantCard,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(8),
            topRight: const Radius.circular(8),
            bottomLeft: Radius.circular(isUser ? 2 : 8),
            bottomRight: Radius.circular(isUser ? 8 : 2),
          ),
          border: isUser ? null : Border.all(color: borderColor),
        ),
        child: SelectableText.rich(
          TextSpan(
            children: _ChatMarkdownParser.toSpans(
              message.text,
              TextStyle(
                color: isUser ? Colors.white : AppThemeColors.text(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: isUser ? 14.5 : 15.5,
                height: 1.75,
                fontWeight: isUser ? FontWeight.w600 : FontWeight.w600,
              ),
            ),
          ),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.start,
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : _ChatColors.line;

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isDark ? AppThemeColors.darkSurfaceAlt : _ChatColors.card,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                color: _ChatColors.gold,
                strokeWidth: 2,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'بيبدأ يكتب...',
              style: TextStyle(
                color: _ChatColors.muted,
                fontFamily: 'NotoSansArabic',
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;

  const _ChatMessage._({required this.text, required this.isUser});

  factory _ChatMessage.user(String text) {
    return _ChatMessage._(text: text, isUser: true);
  }

  factory _ChatMessage.assistant(String text) {
    return _ChatMessage._(text: text, isUser: false);
  }
}

class _StoriesAiService {
  // المفتاح مش مضمّن في الكود ومش متسجل في git.
  // بيتقرا وقت البناء: flutter build apk --dart-define=GEMINI_API_KEY=...
  static const _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  static bool get _isConfigured => _apiKey.trim().isNotEmpty;

  static const _model = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash-lite',
  );

  static const _baseUrl = String.fromEnvironment(
    'GEMINI_BASE_URL',
    defaultValue: 'https://generativelanguage.googleapis.com/v1beta',
  );

  final http.Client _client;

  _StoriesAiService({http.Client? client}) : _client = client ?? http.Client();

  void dispose() => _client.close();

  Stream<String> askStream({
    required String pageText,
    required String pageNumber,
    required String volumeTitle,
    String? chapterTitle,
    String footnote = '',
    required List<_ChatMessage> history,
    required String userMessage,
  }) async* {
    if (!_isConfigured) {
      debugPrint(
        '[AI] GEMINI_API_KEY is not set. Build with '
        '--dart-define=GEMINI_API_KEY=<key> to enable the AI chat.',
      );
      throw const _StoriesAiException(
        'خدمة الشات مش مفعّلة في النسخة دي. باقي التطبيق شغال عادي.',
      );
    }

    try {
      yield* _askStreamInternal(
        pageText: pageText,
        pageNumber: pageNumber,
        volumeTitle: volumeTitle,
        chapterTitle: chapterTitle,
        footnote: footnote,
        history: history,
        userMessage: userMessage,
        includeThinkingConfig: true,
      );
    } on _StoriesAiException catch (e) {
      final msg = e.message.toLowerCase();

      final canRetryWithoutThinking =
          msg.contains('thinking') ||
          msg.contains('thinkingconfig') ||
          msg.contains('unknown name') ||
          msg.contains('invalid json payload') ||
          msg.contains('field');

      if (!canRetryWithoutThinking) rethrow;

      yield* _askStreamInternal(
        pageText: pageText,
        pageNumber: pageNumber,
        volumeTitle: volumeTitle,
        chapterTitle: chapterTitle,
        footnote: footnote,
        history: history,
        userMessage: userMessage,
        includeThinkingConfig: false,
      );
    }
  }

  Stream<String> _askStreamInternal({
    required String pageText,
    required String pageNumber,
    required String volumeTitle,
    String? chapterTitle,
    String footnote = '',
    required List<_ChatMessage> history,
    required String userMessage,
    required bool includeThinkingConfig,
  }) async* {
    final cleanBaseUrl = _baseUrl.replaceAll(RegExp(r'/+$'), '');

    final uri = Uri.parse(
      '$cleanBaseUrl/models/$_model:streamGenerateContent?alt=sse',
    );

    final request = http.Request('POST', uri);

    request.headers.addAll({
      'Content-Type': 'application/json',
      'Accept': 'text/event-stream',
      'x-goog-api-key': _apiKey,
    });

    request.body = jsonEncode(
      _buildRequestBody(
        pageText: pageText,
        pageNumber: pageNumber,
        volumeTitle: volumeTitle,
        chapterTitle: chapterTitle,
        footnote: footnote,
        history: history,
        userMessage: userMessage,
        includeThinkingConfig: includeThinkingConfig,
      ),
    );

    final response = await _client.send(request);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errorBody = await response.stream.bytesToString();
      final decoded = _tryDecode(errorBody);

      final message =
          _extractError(decoded, errorBody) ??
          'رمز الخطأ: ${response.statusCode}';

      throw _StoriesAiException('خدمة الذكاء الاصطناعي رجعت خطأ: $message');
    }

    final lines = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final rawLine in lines) {
      final line = rawLine.trim();

      if (line.isEmpty) continue;

      if (!line.startsWith('data:')) continue;

      final data = line.substring(5).trim();

      if (data.isEmpty || data == '[DONE]') continue;

      final decoded = _tryDecode(data);

      // مهم جدًا:
      // في الـ streaming ممنوع نستخدم _extractError(decoded, data)
      // لأنها ممكن تعتبر أي chunk طبيعي خطأ.
      final error = _extractStreamingError(decoded);
      if (error != null) {
        throw _StoriesAiException('خدمة الذكاء الاصطناعي رجعت خطأ: $error');
      }

      final text = _extractOutputText(decoded);

      if (text != null && text.isNotEmpty) {
        yield text;
      }
    }
  }

  static Map<String, Object> _buildRequestBody({
    required String pageText,
    required String pageNumber,
    required String volumeTitle,
    String? chapterTitle,
    String footnote = '',
    required List<_ChatMessage> history,
    required String userMessage,
    required bool includeThinkingConfig,
  }) {
    final generationConfig = <String, Object>{
      'temperature': 0.25,
      'topP': 0.8,
      'maxOutputTokens': 1000,
      'candidateCount': 1,
    };

    if (includeThinkingConfig) {
      generationConfig['thinkingConfig'] = {'thinkingBudget': 0};
    }

    return {
      'systemInstruction': {
        'parts': [
          {'text': _instructions},
        ],
      },
      'contents': _buildContents(
        pageText: pageText,
        pageNumber: pageNumber,
        volumeTitle: volumeTitle,
        chapterTitle: chapterTitle,
        footnote: footnote,
        history: history,
        userMessage: userMessage,
      ),
      'generationConfig': generationConfig,
    };
  }

  static const String _instructions = '''
أنت مساعد عربي متخصص في شرح النصوص التاريخية الإسلامية من كتاب "البداية والنهاية" للحافظ ابن كثير.
اكتب باللهجة المصرية الواضحة والمحترمة.
وضّح الأحداث والشخصيات والسياق التاريخي الموجود في النص فقط.
استخرج الدروس والعبر المستفادة بنقاط واضحة.
لا تخترع معلومات تاريخية أو أحكام غير موجودة في النص.
لو في معلومة محتاجة تحقق أو مسألة خلافية، قل للمستخدم يرجع لأهل العلم.
خلي الرد منظم، دافئ، مباشر، ومختصر نسبيًا.
''';

  static List<Map<String, Object>> _buildContents({
    required String pageText,
    required String pageNumber,
    required String volumeTitle,
    String? chapterTitle,
    String footnote = '',
    required List<_ChatMessage> history,
    required String userMessage,
  }) {
    final buffer = StringBuffer()
      ..writeln('بيانات النص من كتاب البداية والنهاية:')
      ..writeln('القسم: $volumeTitle')
      ..writeln('رقم الصفحة: $pageNumber');

    if (chapterTitle != null && chapterTitle.isNotEmpty) {
      buffer.writeln('عنوان الموضوع: $chapterTitle');
    }

    buffer
      ..writeln()
      ..writeln('نص الصفحة:')
      ..writeln(pageText);

    if (footnote.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('الحاشية:')
        ..writeln(footnote);
    }

    buffer
      ..writeln()
      ..writeln('لو ده أول طلب شرح، رتّب الإجابة كده:')
      ..writeln('1. ملخص عام للنص والأحداث.')
      ..writeln('2. شرح مختصر للألفاظ أو العبارات الصعبة.')
      ..writeln('3. أهم الشخصيات أو الأحداث المذكورة.')
      ..writeln('4. الدروس والعبر المستفادة في نقاط.')
      ..writeln('5. تطبيق عملي بسيط.')
      ..writeln()
      ..writeln('المحادثة السابقة:');

    final recentHistory = history.length > 4
        ? history.sublist(history.length - 4)
        : history;

    if (recentHistory.isEmpty) {
      buffer.writeln('لا توجد محادثة سابقة.');
    } else {
      for (final message in recentHistory) {
        buffer.writeln(
          '${message.isUser ? 'المستخدم' : 'المساعد'}: ${message.text}',
        );
      }
    }

    buffer
      ..writeln()
      ..writeln('رسالة المستخدم الحالية:')
      ..writeln(userMessage);

    return [
      {
        'role': 'user',
        'parts': [
          {'text': buffer.toString()},
        ],
      },
    ];
  }

  static Map<String, dynamic> _tryDecode(String body) {
    try {
      final decoded = jsonDecode(body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}

    return const {};
  }

  static String? _extractError(Map<String, dynamic> decoded, String rawBody) {
    final error = decoded['error'];

    if (error is Map<String, dynamic>) {
      final message = error['message'];

      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }

    if (error is String && error.trim().isNotEmpty) {
      return error;
    }

    final message = decoded['message'];

    if (message is String && message.trim().isNotEmpty) {
      return message;
    }

    final promptFeedback = decoded['promptFeedback'];

    if (promptFeedback is Map<String, dynamic>) {
      final blockReason = promptFeedback['blockReason'];

      if (blockReason is String && blockReason.trim().isNotEmpty) {
        return 'Gemini blocked the request: $blockReason';
      }
    }

    if (rawBody.trim().isNotEmpty && rawBody.length <= 800) {
      return rawBody;
    }

    return null;
  }

  static String? _extractStreamingError(Map<String, dynamic> decoded) {
    final error = decoded['error'];

    if (error is Map<String, dynamic>) {
      final message = error['message'];

      if (message is String && message.trim().isNotEmpty) {
        return message;
      }
    }

    if (error is String && error.trim().isNotEmpty) {
      return error;
    }

    final message = decoded['message'];

    if (message is String && message.trim().isNotEmpty) {
      return message;
    }

    final promptFeedback = decoded['promptFeedback'];

    if (promptFeedback is Map<String, dynamic>) {
      final blockReason = promptFeedback['blockReason'];

      if (blockReason is String && blockReason.trim().isNotEmpty) {
        return 'Gemini blocked the request: $blockReason';
      }
    }

    return null;
  }

  static String? _extractOutputText(Map<String, dynamic> decoded) {
    final candidates = decoded['candidates'];

    if (candidates is List && candidates.isNotEmpty) {
      final parts = <String>[];

      for (final candidate in candidates) {
        if (candidate is! Map<String, dynamic>) continue;

        final content = candidate['content'];

        if (content is! Map<String, dynamic>) continue;

        final contentParts = content['parts'];

        if (contentParts is! List) continue;

        for (final part in contentParts) {
          if (part is! Map<String, dynamic>) continue;

          final text = part['text'];

          if (text is String && text.isNotEmpty) {
            parts.add(text);
          }
        }

        if (parts.isNotEmpty) break;
      }

      if (parts.isNotEmpty) {
        return parts.join('');
      }
    }

    final choices = decoded['choices'];

    if (choices is List && choices.isNotEmpty) {
      final firstChoice = choices.first;

      if (firstChoice is Map<String, dynamic>) {
        final message = firstChoice['message'];

        if (message is Map<String, dynamic>) {
          final content = message['content'];

          if (content is String && content.isNotEmpty) {
            return content;
          }
        }
      }
    }

    final outputText = decoded['output_text'];

    if (outputText is String && outputText.isNotEmpty) {
      return outputText;
    }

    final output = decoded['output'];

    if (output is! List) return null;

    final parts = <String>[];

    for (final item in output) {
      if (item is! Map<String, dynamic>) continue;

      final content = item['content'];

      if (content is! List) continue;

      for (final contentItem in content) {
        if (contentItem is! Map<String, dynamic>) continue;

        final text = contentItem['text'];

        if (text is String && text.isNotEmpty) {
          parts.add(text);
        }
      }
    }

    if (parts.isEmpty) return null;

    return parts.join('');
  }
}

class _StoriesAiException implements Exception {
  final String message;

  const _StoriesAiException(this.message);
}

class _ChatColors {
  static const Color card = Color(0xFFF8FBFA);
  static const Color field = Color(0xFFF7FAF9);
  static const Color muted = Color(0xFF75827F);
  static const Color line = Color(0xFFE0ECE8);

  static const Color primary = app_colors.primaryColor;
  static const Color gold = app_colors.primaryColor;
  static const Color fab = app_colors.primaryColor;
}

/// تنسيق بسيط لردود الشات: **عريض** و ### عنوان.
class _ChatMarkdownParser {
  static final _boldPattern = RegExp(r'\*\*(.+?)\*\*');
  static final _heading3Pattern = RegExp(r'^###\s*(.*)$');

  static List<TextSpan> toSpans(String text, TextStyle baseStyle) {
    final spans = <TextSpan>[];
    final lines = text.split('\n');
    final baseSize = baseStyle.fontSize ?? 15.5;

    for (var i = 0; i < lines.length; i++) {
      if (i > 0) {
        spans.add(TextSpan(text: '\n', style: baseStyle));
      }

      final line = lines[i];
      final headingMatch = _heading3Pattern.firstMatch(line);

      if (headingMatch != null) {
        final headingText = headingMatch.group(1)?.trim() ?? '';

        if (headingText.isNotEmpty) {
          spans.addAll(
            _boldSpans(
              headingText,
              baseStyle.copyWith(
                fontSize: baseSize + 2.5,
                fontWeight: FontWeight.w600,
                height: 1.55,
              ),
            ),
          );
        }

        continue;
      }

      spans.addAll(_boldSpans(line, baseStyle));
    }

    if (spans.isEmpty) {
      spans.add(TextSpan(text: text, style: baseStyle));
    }

    return spans;
  }

  static List<TextSpan> _boldSpans(String text, TextStyle style) {
    final spans = <TextSpan>[];
    var cursor = 0;

    for (final match in _boldPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(text: text.substring(cursor, match.start), style: style),
        );
      }

      spans.add(
        TextSpan(
          text: match.group(1),
          style: style.copyWith(fontWeight: FontWeight.w600),
        ),
      );

      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor), style: style));
    }

    if (spans.isEmpty && text.isNotEmpty) {
      spans.add(TextSpan(text: text, style: style));
    }

    return spans;
  }
}
