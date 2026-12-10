import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/models/vocab_models.dart';
import 'web_audio_player.dart';

/// Dual-layer pronunciation service:
/// 1. On Web (when online & enabled), plays real studio American English word
///    audio via browser `<audio>` so desktop Chrome/Edge never sounds robotic.
/// 2. Falls back seamlessly to `flutter_tts` with async `getVoices` retry and
///    ranked voice selection favoring Natural/Neural/Google US voices over
///    legacy Windows SAPI voices (David/Zira/Mark).
class PronunciationService {
  PronunciationService()
      : _tts = FlutterTts(),
        _webAudio = WebAudioPlayer();

  final FlutterTts _tts;
  final WebAudioPlayer _webAudio;
  final ValueNotifier<bool> isSpeaking = ValueNotifier<bool>(false);
  bool _initialized = false;
  bool _voiceSelected = false;
  bool preferOnlineHumanVoice = true;

  Future<void> _ensureInitialized() async {
    if (_initialized) {
      if (!_voiceSelected) {
        await _selectPreferredEnglishVoice();
      }
      return;
    }
    _initialized = true;

    try {
      await _tts.setLanguage('en-US');
      // Web SpeechSynthesis uses 1.0 as normal speed (0.88 feels calm and natural),
      // while native iOS/Android flutter_tts uses ~0.48 as normal speed.
      await _tts.setSpeechRate(kIsWeb ? 0.88 : 0.48);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);

      await _selectPreferredEnglishVoice();

      if (!kIsWeb && Platform.isIOS) {
        await _tts.setSharedInstance(true);
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          <IosTextToSpeechAudioCategoryOptions>[
            IosTextToSpeechAudioCategoryOptions.allowBluetooth,
            IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          ],
          IosTextToSpeechAudioMode.spokenAudio,
        );
      }

      _tts.setStartHandler(() {
        isSpeaking.value = true;
      });
      _tts.setCompletionHandler(() {
        isSpeaking.value = false;
      });
      _tts.setCancelHandler(() {
        isSpeaking.value = false;
      });
      _tts.setErrorHandler((_) {
        isSpeaking.value = false;
      });
    } catch (_) {
      isSpeaking.value = false;
    }
  }

  int _scoreVoiceName(String lowerName) {
    var score = 0;
    if (lowerName.contains('natural') || lowerName.contains('neural')) {
      score += 120;
    }
    if (lowerName.contains('google us english')) {
      score += 110;
    }
    if (lowerName.contains('aria') ||
        lowerName.contains('jenny') ||
        lowerName.contains('guy')) {
      score += 40;
    }
    if (lowerName.contains('samantha') ||
        lowerName.contains('ava') ||
        lowerName.contains('allison') ||
        lowerName.contains('enhanced') ||
        lowerName.contains('premium')) {
      score += 75;
    }
    if (lowerName.contains('online')) {
      score += 30;
    }
    // Penalize legacy robotic Windows SAPI desktop voices.
    if (lowerName.contains('david') ||
        lowerName.contains('zira') ||
        lowerName.contains('mark') ||
        lowerName.contains('desktop')) {
      score -= 80;
    }
    return score;
  }

  Future<void> _selectPreferredEnglishVoice() async {
    try {
      List<dynamic> rawVoices = const <dynamic>[];
      // Browsers populate speechSynthesis.getVoices() asynchronously.
      final attempts = kIsWeb ? 5 : 1;
      for (var i = 0; i < attempts; i++) {
        final v = await _tts.getVoices;
        if (v is List && v.isNotEmpty) {
          rawVoices = v;
          final hasHighQuality = rawVoices.any((item) {
            if (item is! Map) return false;
            final n = (item['name'] ?? '').toString().toLowerCase();
            return n.contains('natural') ||
                n.contains('neural') ||
                n.contains('google us english');
          });
          if (hasHighQuality || !kIsWeb) break;
        }
        if (i + 1 < attempts) {
          await Future<void>.delayed(const Duration(milliseconds: 220));
        }
      }

      if (rawVoices.isEmpty) return;

      final usVoices = <Map<String, String>>[];
      final anyEnVoices = <Map<String, String>>[];
      for (final item in rawVoices) {
        if (item is! Map) continue;
        final name = (item['name'] ?? '').toString();
        final locale = (item['locale'] ?? '').toString();
        if (name.isEmpty) continue;
        final normLocale = locale.replaceAll('_', '-').toLowerCase();
        final entry = <String, String>{'name': name, 'locale': locale};
        if (normLocale == 'en-us' || normLocale.startsWith('en-us-')) {
          usVoices.add(entry);
        } else if (normLocale.startsWith('en-')) {
          anyEnVoices.add(entry);
        }
      }

      final pool = usVoices.isNotEmpty ? usVoices : anyEnVoices;
      if (pool.isEmpty) return;

      pool.sort((a, b) {
        final sa = _scoreVoiceName(a['name']!.toLowerCase());
        final sb = _scoreVoiceName(b['name']!.toLowerCase());
        return sb.compareTo(sa);
      });

      await _tts.setVoice(pool.first);
      _voiceSelected = true;
    } catch (_) {
      // Fall back silently to default en-US voice.
    }
  }

  bool _isShortWordQuery(String text) {
    if (text.length > 32) return false;
    if (text.contains('.') || text.contains(',') || text.contains('?')) {
      return false;
    }
    return text.split(RegExp(r'\s+')).length <= 2;
  }

  /// Speaks a [VocabWord], prioritizing `word.ttsText ?? word.word`.
  Future<void> speakWord(VocabWord word) async {
    await speakText(word.effectiveTtsText);
  }

  /// Speaks arbitrary English text (e.g. derived forms, variants, or example sentences).
  Future<void> speakText(String rawText) async {
    final normalized = rawText.replaceAll('\u2019', "'").trim();
    if (normalized.isEmpty) return;

    await stop();

    // Layer 1 (Web): Real human studio US pronunciation for single words / short phrases.
    if (kIsWeb && preferOnlineHumanVoice && _isShortWordQuery(normalized)) {
      isSpeaking.value = true;
      final url =
          'https://dict.youdao.com/dictvoice?audio=${Uri.encodeComponent(normalized)}&type=2';
      final played = await _webAudio.playUrl(url);
      if (played) {
        isSpeaking.value = false;
        return;
      }
    }

    // Layer 2: Natural Web Speech API / Native OS TTS fallback.
    await _ensureInitialized();
    try {
      await _tts.stop();
      isSpeaking.value = true;
      await _tts.speak(normalized);
    } catch (_) {
      isSpeaking.value = false;
    }
  }

  Future<void> stop() async {
    try {
      _webAudio.stop();
      await _tts.stop();
    } finally {
      isSpeaking.value = false;
    }
  }

  void dispose() {
    _webAudio.stop();
    _tts.stop();
    isSpeaking.dispose();
  }
}
