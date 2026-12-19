import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/models/vocab_models.dart';
import 'web_audio_player.dart';
import 'web_speech_engine.dart';

/// Dual-layer pronunciation service:
/// 1. On Web (when online & enabled), single words play real studio American
///    English MP3 via browser `<audio>`.
/// 2. Full sentences (and offline words) on Web use [WebSpeechEngine] directly
///    against native `window.speechSynthesis` (bypassing `flutter_tts_web` voice
///    bugs) with natural sentence cadence (`rate: 0.96`).
/// 3. Native Android/iOS/Desktop uses `flutter_tts` with distinct word vs.
///    sentence rates (`0.48` vs. `0.52`).
class PronunciationService {
  PronunciationService()
      : _tts = FlutterTts(),
        _webAudio = WebAudioPlayer(),
        _webSpeech = WebSpeechEngine();

  final FlutterTts _tts;
  final WebAudioPlayer _webAudio;
  final WebSpeechEngine _webSpeech;
  final ValueNotifier<bool> isSpeaking = ValueNotifier<bool>(false);
  bool _initialized = false;
  bool preferOnlineHumanVoice = true;
  int _playToken = 0;

  bool get supportsWebVoicePicker => kIsWeb && _webSpeech.isSupported;
  String? get activeWebVoiceName => _webSpeech.activeVoiceName;

  Future<List<({String name, String lang})>> listWebEnglishVoices() =>
      _webSpeech.listEnglishVoices();

  void setPreferredWebVoice(String? voiceName) {
    _webSpeech.setPreferredVoiceName(voiceName);
  }

  Future<void> _ensureNativeInitialized() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);

      if (Platform.isIOS) {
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

  /// Speaks arbitrary English text (words, derived forms, or full example sentences).
  Future<void> speakText(String rawText) async {
    final normalized = rawText.replaceAll('\u2019', "'").trim();
    if (normalized.isEmpty) return;

    final token = ++_playToken;
    await _stopInternal();
    if (token != _playToken) return;

    final isShortWord = _isShortWordQuery(normalized);

    if (kIsWeb) {
      // Layer 1 (Web online): Real studio US human pronunciation MP3 for words
      // and short sentences alike (prevents sentence fallback always being robot).
      if (preferOnlineHumanVoice && normalized.length <= 160) {
        isSpeaking.value = true;
        final url =
            'https://dict.youdao.com/dictvoice?audio=${Uri.encodeComponent(normalized)}&type=2';
        final played = await _webAudio.playUrl(url);
        if (token != _playToken) return;
        if (played) {
          isSpeaking.value = false;
          return;
        }
      }

      // Layer 2 (Web offline / blocked fallback): Direct native SpeechSynthesis.
      if (_webSpeech.isSupported) {
        if (token != _playToken) return;
        isSpeaking.value = true;
        await _webSpeech.speak(
          normalized,
          rate: isShortWord ? 0.90 : 0.96,
          onStart: () {
            if (token == _playToken) isSpeaking.value = true;
          },
          onDone: () {
            if (token == _playToken) isSpeaking.value = false;
          },
        );
        return;
      }
    }

    // Native Android / iOS / Desktop TTS
    await _ensureNativeInitialized();
    if (token != _playToken) return;
    try {
      await _tts.stop();
      if (token != _playToken) return;
      await _tts.setSpeechRate(isShortWord ? 0.48 : 0.52);
      if (token != _playToken) return;
      isSpeaking.value = true;
      await _tts.speak(normalized);
    } catch (_) {
      if (token == _playToken) {
        isSpeaking.value = false;
      }
    }
  }

  Future<void> _stopInternal() async {
    try {
      _webAudio.stop();
      _webSpeech.stop();
      if (!kIsWeb) {
        await _tts.stop();
      }
    } finally {
      isSpeaking.value = false;
    }
  }

  Future<void> stop() async {
    _playToken++;
    await _stopInternal();
  }

  void dispose() {
    _playToken++;
    _webAudio.stop();
    _webSpeech.stop();
    if (!kIsWeb) {
      _tts.stop();
    }
    isSpeaking.dispose();
  }
}
