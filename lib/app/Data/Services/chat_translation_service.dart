import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:fgtracker/features/language/language_options.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
class ChatTranslationService extends GetxService {
  static ChatTranslationService get instance {
    if (!Get.isRegistered<ChatTranslationService>()) {
      return Get.put(ChatTranslationService(), permanent: true);
    }
    return Get.find<ChatTranslationService>();
  }

  static const int _ttsMaxChunkLength = 160;
  static const int _translateMaxChunkLength = 350;
  static const Map<String, String> _ttsHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
  };

  static const String _chatLangPrefKey = 'chat_translation_language';
  static const String _perChatLangPrefKey = 'chat_translation_languages_v1';

  final RxString selectedChatLanguage = 'en'.obs;
  final RxMap<String, String> chatLanguages = <String, String>{}.obs;
  final RxString activeChatKey = ''.obs;
  final RxMap<String, String> translations = <String, String>{}.obs;
  final RxMap<String, bool> isTranslating = <String, bool>{}.obs;
  final RxMap<String, bool> showTranslated = <String, bool>{}.obs;

  final AudioPlayer _audioPlayer = AudioPlayer();
  final RxString currentlyPlayingId = ''.obs;
  final RxBool isAudioLoading = false.obs;

  StreamSubscription<PlayerState>? _playerStateSub;
  int _playbackSessionId = 0;
  List<String> _pendingChunks = const [];
  int _currentChunkIndex = 0;
  String _currentLang = 'en';
  bool _audioSessionConfigured = false;

  @override
  void onInit() {
    super.onInit();
    loadSelectedLanguage();
    _playerStateSub = _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _onChunkCompleted();
      }
    });
  }

  Future<void> loadSelectedLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = (prefs.getString(_chatLangPrefKey) ?? '').trim();
      if (saved.isNotEmpty && kAppLanguages.any((l) => l.code == saved)) {
        selectedChatLanguage.value = saved;
      } else {
        selectedChatLanguage.value = 'en';
      }
      final rawMap = (prefs.getString(_perChatLangPrefKey) ?? '').trim();
      if (rawMap.isNotEmpty) {
        final decoded = jsonDecode(rawMap);
        if (decoded is Map) {
          final next = <String, String>{};
          decoded.forEach((k, v) {
            final code = (v ?? '').toString().trim();
            if (code.isNotEmpty && kAppLanguages.any((l) => l.code == code)) {
              next[k.toString()] = code;
            }
          });
          chatLanguages.assignAll(next);
        }
      }
    } catch (_) {
      selectedChatLanguage.value = 'en';
    }
  }

  void setActiveChatKey(String chatKey) {
    activeChatKey.value = chatKey.trim();
  }

  String languageForChat([String? chatKey]) {
    final key = (chatKey ?? activeChatKey.value).trim();
    if (key.isNotEmpty) {
      final perChat = chatLanguages[key];
      if (perChat != null && perChat.isNotEmpty) {
        return perChat;
      }
      return 'en';
    }
    return selectedChatLanguage.value;
  }

  Future<void> setChatTranslationLanguage(String code, {String? chatKey}) async {
    final normalized = code.trim();
    if (normalized.isEmpty) return;
    final key = (chatKey ?? '').trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (key.isNotEmpty) {
        chatLanguages[key] = normalized;
        chatLanguages.refresh();
        await prefs.setString(_perChatLangPrefKey, jsonEncode(Map<String, String>.from(chatLanguages)));
      } else {
        selectedChatLanguage.value = normalized;
        await prefs.setString(_chatLangPrefKey, normalized);
      }
    } catch (_) {}
    resetVisibility();
  }

  static LanguageOption languageOptionFor(String code) {
    return kAppLanguages.firstWhere(
      (l) => l.code == code,
      orElse: () => kAppLanguages.first,
    );
  }

  static String apiLangCode(String code) {
    if (code == 'zh_Hant') return 'zh-TW';
    if (code == 'zh_Hans') return 'zh-CN';
    return code;
  }

  @override
  void onClose() {
    _playbackSessionId++;
    _playerStateSub?.cancel();
    _audioPlayer.dispose();
    super.onClose();
  }

  /// Splits [text] into chunks of at most [maxLength] characters without cutting
  /// words in half when a natural sentence/whitespace boundary exists.
  @visibleForTesting
  static List<String> splitTextIntoChunks(String text, {int maxLength = 160}) {
    final normalized = text.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const [];
    if (maxLength <= 0 || normalized.length <= maxLength) {
      return [normalized];
    }

    final chunks = <String>[];
    var start = 0;
    final len = normalized.length;

    while (start < len) {
      while (start < len && normalized[start].trim().isEmpty) {
        start++;
      }
      if (start >= len) break;

      final remaining = len - start;
      if (remaining <= maxLength) {
        final tail = normalized.substring(start).trim();
        if (tail.isNotEmpty) chunks.add(tail);
        break;
      }

      final windowEnd = start + maxLength;
      final window = normalized.substring(start, windowEnd);
      final minSplitOffset = (maxLength * 0.35).floor();

      // 1. Prefer sentence / clause boundary (newline or punctuation + space).
      int splitOffset = -1;
      final sentenceBoundary =
          RegExp(r'[\n।.!?;,](?=\s|$)').allMatches(window).toList();
      for (var i = sentenceBoundary.length - 1; i >= 0; i--) {
        final candidate = sentenceBoundary[i].end;
        if (candidate >= minSplitOffset) {
          splitOffset = candidate;
          break;
        }
      }

      // 2. Fallback to last whitespace boundary.
      if (splitOffset == -1) {
        final lastSpace = window.lastIndexOf(RegExp(r'\s'));
        if (lastSpace > 0) {
          splitOffset = lastSpace;
        }
      }

      // 3. Hard split only if there is a single unbroken token > maxLength.
      if (splitOffset <= 0) {
        splitOffset = maxLength;
      }

      final end = math.min(start + splitOffset, len);
      final piece = normalized.substring(start, end).trim();
      if (piece.isNotEmpty) {
        chunks.add(piece);
      }
      start = end;
    }

    return chunks;
  }

  /// Translate given text dynamically via translation APIs
  Future<String?> translateText(String messageId, String text,
      {String targetLang = 'hi'}) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return null;

    final cacheKey = '${messageId}_$targetLang';
    if (translations.containsKey(cacheKey)) {
      showTranslated[cacheKey] = true;
      showTranslated.refresh();
      return translations[cacheKey];
    }

    try {
      isTranslating[messageId] = true;
      isTranslating.refresh();

      // Preserve paragraph structure while chunking long paragraphs so GET
      // requests stay well below URI length limits.
      final paragraphs = cleanText.replaceAll('\r\n', '\n').split('\n');
      final translatedParagraphs = <String>[];
      var anyTranslated = false;

      for (final para in paragraphs) {
        final trimmedPara = para.trim();
        if (trimmedPara.isEmpty) {
          translatedParagraphs.add('');
          continue;
        }

        final chunks = splitTextIntoChunks(
          trimmedPara,
          maxLength: _translateMaxChunkLength,
        );
        final translatedChunks = <String>[];

        for (final chunk in chunks) {
          final translatedChunk = await _translateSingleChunk(chunk, targetLang);
          if (translatedChunk == null || translatedChunk.isEmpty) {
            return null;
          }
          anyTranslated = true;
          translatedChunks.add(translatedChunk);
        }

        translatedParagraphs.add(translatedChunks.join(' '));
      }

      if (anyTranslated) {
        var finalTranslated = translatedParagraphs.join('\n').trim();

        if (RegExp(r'^(hi|hey|hii|hiii)\b', caseSensitive: false)
            .hasMatch(cleanText)) {
          finalTranslated = finalTranslated.replaceFirst(
              RegExp(r'^(नमस्ते|नमस्कार)\s*([,!।]*)'), 'हाय ');
        } else if (RegExp(r'^(hello|hlo)\b', caseSensitive: false)
            .hasMatch(cleanText)) {
          finalTranslated = finalTranslated.replaceFirst(
              RegExp(r'^(नमस्ते|नमस्कार)\s*([,!।]*)'), 'हैलो ');
        }

        translations[cacheKey] = finalTranslated;
        showTranslated[cacheKey] = true;
        translations.refresh();
        showTranslated.refresh();
        return finalTranslated;
      }
    } catch (e) {
      AppLog.d('❌ [ChatTranslationService] Dynamic Translation Error: $e');
    } finally {
      isTranslating[messageId] = false;
      isTranslating.refresh();
    }
    return null;
  }

  Future<String?> _translateSingleChunk(String chunk, String targetLang) async {
    final tl = apiLangCode(targetLang);
    // 1. Primary: Google Translate GTX API
    try {
      final url = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=$tl&dt=t&q=${Uri.encodeComponent(chunk)}',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        if (data is List && data.isNotEmpty && data[0] is List) {
          final sb = StringBuffer();
          for (final segment in data[0]) {
            if (segment is List &&
                segment.isNotEmpty &&
                segment[0] != null) {
              sb.write(segment[0].toString());
            }
          }
          final res = sb.toString().trim();
          if (res.isNotEmpty) return res;
        }
      }
    } catch (e) {
      AppLog.d('⚠️ [ChatTranslationService] GTX API Error: $e');
    }

    // 2. Fallback: Dict-Chrome API
    try {
      final fallbackUrl = Uri.parse(
        'https://clients5.google.com/translate_a/t?client=dict-chrome-ex&sl=auto&tl=$tl&q=${Uri.encodeComponent(chunk)}',
      );
      final fallbackRes =
          await http.get(fallbackUrl).timeout(const Duration(seconds: 8));
      if (fallbackRes.statusCode == 200) {
        final dynamic fbData = jsonDecode(fallbackRes.body);
        if (fbData is List && fbData.isNotEmpty) {
          if (fbData[0] is String && fbData[0].toString().isNotEmpty) {
            return fbData[0].toString().trim();
          } else if (fbData[0] is List && fbData[0].isNotEmpty) {
            return fbData[0][0].toString().trim();
          }
        }
      }
    } catch (e) {
      AppLog.d('⚠️ [ChatTranslationService] Dict-Chrome API Error: $e');
    }

    return null;
  }

  /// Reset all open translated cards so messages start closed when entering chat
  void resetVisibility() {
    showTranslated.clear();
    showTranslated.refresh();
  }

  /// Returns `true` when [text] is predominantly Devanagari (Hindi) rather
  /// than Latin (English). Using majority script prevents a long English
  /// message containing a single Hindi word or symbol from flipping to English.
  static bool isMostlyHindi(String text) {
    final devanagariCount = RegExp(r'[\u0900-\u097F]').allMatches(text).length;
    if (devanagariCount == 0) return false;
    final latinCount = RegExp(r'[A-Za-z]').allMatches(text).length;
    return devanagariCount >= latinCount;
  }

  /// Target language for translation given [selectedCode].
  ///
  /// When English (`'en'`) is selected (default):
  /// - English/other messages translate to Hindi (`'hi'`).
  /// - Mostly-Hindi messages translate to English (`'en'`).
  /// When any other language is selected, messages translate directly to that
  /// selected language.
  static String resolveTargetLangFor(String text, String selectedCode) {
    if (selectedCode.isEmpty || selectedCode == 'en') {
      return isMostlyHindi(text) ? 'en' : 'hi';
    }
    return selectedCode;
  }

  /// Target language for translation using the per-chat (or active chat) language setting.
  static String detectTargetLang(String text, {String? chatKey}) =>
      resolveTargetLangFor(text, instance.languageForChat(chatKey));

  /// Left swipe on a received message: translate it (Hindi <-> English, the
  /// same rule as the "Translate" link under the bubble), or hide/show the
  /// translation if it was already fetched.
  Future<void> toggleForSwipe(String messageId, String text,
      {String? chatKey}) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final targetLang = detectTargetLang(clean, chatKey: chatKey);
    if (translations.containsKey('${messageId}_$targetLang')) {
      toggleTranslationVisibility(messageId, targetLang: targetLang);
      return;
    }
    await translateText(messageId, clean, targetLang: targetLang);
  }

  /// Toggle showing the translated box
  void toggleTranslationVisibility(String messageId,
      {String targetLang = 'hi'}) {
    final cacheKey = '${messageId}_$targetLang';
    final current = showTranslated[cacheKey] ?? false;
    showTranslated[cacheKey] = !current;
    showTranslated.refresh();
  }

  Future<void> _ensureAudioSession() async {
    if (_audioSessionConfigured) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.none,
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.speech,
          usage: AndroidAudioUsage.media,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
      ));
      await session.setActive(true);
      _audioSessionConfigured = true;
    } catch (e) {
      AppLog.d('⚠️ [ChatTranslationService] AudioSession error: $e');
    }
  }

  /// Play TTS audio for [text], automatically splitting long messages into
  /// <= 160-character chunks and reading them sequentially end-to-end.
  Future<void> playAudio(String audioId, String text,
      {String lang = 'en'}) async {
    try {
      if (currentlyPlayingId.value == audioId) {
        await stopAudio();
        return;
      }

      final chunks = splitTextIntoChunks(text, maxLength: _ttsMaxChunkLength);
      if (chunks.isEmpty) return;

      final sessionId = ++_playbackSessionId;
      await _audioPlayer.stop();
      if (_playbackSessionId != sessionId) return;

      _pendingChunks = chunks;
      _currentChunkIndex = 0;
      _currentLang = lang;
      currentlyPlayingId.value = audioId;
      isAudioLoading.value = true;

      await _ensureAudioSession();
      if (_playbackSessionId != sessionId) return;

      await _playCurrentChunk(sessionId);
    } catch (e) {
      AppLog.d('❌ [ChatTranslationService] Error playing TTS: $e');
      _resetPlaybackState();
    }
  }

  Future<void> _playCurrentChunk(int sessionId) async {
    while (_playbackSessionId == sessionId &&
        _currentChunkIndex < _pendingChunks.length) {
      final chunk = _pendingChunks[_currentChunkIndex];
      final encoded = Uri.encodeComponent(chunk);
      final ttsUrl =
          'https://translate.google.com/translate_tts?ie=UTF-8&tl=${apiLangCode(_currentLang)}&client=tw-ob&q=$encoded';

      try {
        isAudioLoading.value = _currentChunkIndex == 0;
        await _audioPlayer
            .setUrl(ttsUrl, headers: _ttsHeaders)
            .timeout(const Duration(seconds: 8));
        if (_playbackSessionId != sessionId) return;

        isAudioLoading.value = false;
        await _audioPlayer.play();
        return;
      } catch (e) {
        AppLog.d(
            '⚠️ [ChatTranslationService] Chunk $_currentChunkIndex TTS error: $e');
        _currentChunkIndex++;
      }
    }

    if (_playbackSessionId == sessionId) {
      _resetPlaybackState();
    }
  }

  void _onChunkCompleted() {
    final sessionId = _playbackSessionId;
    if (currentlyPlayingId.value.isEmpty) return;

    _currentChunkIndex++;
    if (_currentChunkIndex < _pendingChunks.length) {
      unawaited(_playCurrentChunk(sessionId));
    } else {
      _resetPlaybackState();
    }
  }

  void _resetPlaybackState() {
    _pendingChunks = const [];
    _currentChunkIndex = 0;
    currentlyPlayingId.value = '';
    isAudioLoading.value = false;
  }

  /// Stop current audio
  Future<void> stopAudio() async {
    _playbackSessionId++;
    _resetPlaybackState();
    try {
      await _audioPlayer.stop();
    } catch (_) {}
  }
}
