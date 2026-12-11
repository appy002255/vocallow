import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';

@JS('window.speechSynthesis')
external _JsSpeechSynthesis? get _speechSynthesis;

extension type _JsSpeechSynthesis._(JSObject _) implements JSObject {
  external JSArray<_JsSpeechVoice> getVoices();
  external void speak(_JsSpeechUtterance utterance);
  external void cancel();
}

extension type _JsSpeechVoice._(JSObject _) implements JSObject {
  external JSString get name;
  external JSString get lang;
}

@JS('SpeechSynthesisUtterance')
extension type _JsSpeechUtterance._(JSObject _) implements JSObject {
  external factory _JsSpeechUtterance([JSString? text]);

  external set lang(JSString value);
  external set rate(JSNumber value);
  external set pitch(JSNumber value);
  external set volume(JSNumber value);
  external set voice(_JsSpeechVoice? value);
  external set onstart(JSFunction? handler);
  external set onend(JSFunction? handler);
  external set onerror(JSFunction? handler);
}

/// Direct browser `window.speechSynthesis` engine via `dart:js_interop`.
///
/// Bypasses `flutter_tts_web` voice-matching bugs by attaching the real native
/// `SpeechSynthesisVoice` object directly to `SpeechSynthesisUtterance.voice`,
/// prioritizing Edge Natural/Neural, Google US English, and Apple Samantha/Ava
/// voices over legacy Windows SAPI desktop voices (David/Zira/Mark).
class WebSpeechEngine {
  String? _preferredVoiceName;
  String? _activeVoiceName;
  List<_JsSpeechVoice> _cachedEnglishVoices = <_JsSpeechVoice>[];

  bool get isSupported => _speechSynthesis != null;
  String? get activeVoiceName => _activeVoiceName;

  void setPreferredVoiceName(String? name) {
    final trimmed = name?.trim();
    _preferredVoiceName = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    if (_preferredVoiceName != null) {
      _activeVoiceName = _preferredVoiceName;
    }
  }

  int _scoreVoice(String name, String lang) {
    final lowerName = name.toLowerCase();
    final lowerLang = lang.replaceAll('_', '-').toLowerCase();
    var score = 0;

    if (lowerLang == 'en-us' || lowerLang.startsWith('en-us-')) {
      score += 35;
    } else if (lowerLang == 'en-gb' || lowerLang.startsWith('en-gb-')) {
      score += 20;
    } else if (lowerLang.startsWith('en')) {
      score += 10;
    }

    if (lowerName.contains('natural') || lowerName.contains('neural')) {
      score += 140;
    }
    if (lowerName.contains('google us english')) {
      score += 125;
    } else if (lowerName.contains('google uk english')) {
      score += 105;
    } else if (lowerName.contains('google')) {
      score += 90;
    }
    if (lowerName.contains('aria') ||
        lowerName.contains('jenny') ||
        lowerName.contains('guy') ||
        lowerName.contains('samantha') ||
        lowerName.contains('ava') ||
        lowerName.contains('allison') ||
        lowerName.contains('enhanced') ||
        lowerName.contains('premium')) {
      score += 80;
    }
    if (lowerName.contains('online')) {
      score += 25;
    }

    // Strongly penalize robotic legacy Windows SAPI desktop voices.
    if (lowerName.contains('david') ||
        lowerName.contains('zira') ||
        lowerName.contains('mark') ||
        lowerName.contains('desktop')) {
      score -= 110;
    }
    return score;
  }

  Future<List<_JsSpeechVoice>> _loadRankedEnglishVoices() async {
    final synth = _speechSynthesis;
    if (synth == null) return const <_JsSpeechVoice>[];

    List<_JsSpeechVoice> allVoices = const <_JsSpeechVoice>[];
    for (var attempt = 0; attempt < 8; attempt++) {
      final list = synth.getVoices().toDart;
      if (list.isNotEmpty) {
        allVoices = list;
        final hasNatural = allVoices.any((v) {
          final n = v.name.toDart.toLowerCase();
          return n.contains('natural') ||
              n.contains('neural') ||
              n.contains('google us english');
        });
        if (hasNatural || attempt >= 3) break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }

    final english = allVoices.where((v) {
      final l = v.lang.toDart.replaceAll('_', '-').toLowerCase();
      return l.startsWith('en');
    }).toList();

    english.sort((a, b) {
      final sa = _scoreVoice(a.name.toDart, a.lang.toDart);
      final sb = _scoreVoice(b.name.toDart, b.lang.toDart);
      return sb.compareTo(sa);
    });

    _cachedEnglishVoices = english;
    return english;
  }

  Future<List<({String name, String lang})>> listEnglishVoices() async {
    final ranked = await _loadRankedEnglishVoices();
    if (_activeVoiceName == null && ranked.isNotEmpty) {
      _activeVoiceName = ranked.first.name.toDart;
    }
    return ranked
        .map((v) => (name: v.name.toDart, lang: v.lang.toDart))
        .toList(growable: false);
  }

  Future<bool> speak(
    String text, {
    double rate = 0.96,
    VoidCallback? onStart,
    VoidCallback? onDone,
  }) async {
    final synth = _speechSynthesis;
    if (synth == null) return false;

    final ranked = _cachedEnglishVoices.isNotEmpty
        ? _cachedEnglishVoices
        : await _loadRankedEnglishVoices();

    _JsSpeechVoice? chosen;
    if (_preferredVoiceName != null) {
      for (final v in ranked) {
        if (v.name.toDart == _preferredVoiceName) {
          chosen = v;
          break;
        }
      }
    }
    chosen ??= ranked.isNotEmpty ? ranked.first : null;
    if (chosen != null) {
      _activeVoiceName = chosen.name.toDart;
    }

    final completer = Completer<bool>();
    try {
      synth.cancel();
      final utter = _JsSpeechUtterance(text.toJS);
      utter.lang = (chosen?.lang.toDart ?? 'en-US').toJS;
      utter.rate = rate.toJS;
      utter.pitch = 1.0.toJS;
      utter.volume = 1.0.toJS;
      if (chosen != null) {
        utter.voice = chosen;
      }

      utter.onstart = (() {
        onStart?.call();
      }).toJS;

      utter.onend = (() {
        onDone?.call();
        if (!completer.isCompleted) completer.complete(true);
      }).toJS;

      utter.onerror = (() {
        onDone?.call();
        if (!completer.isCompleted) completer.complete(false);
      }).toJS;

      synth.speak(utter);
      return await completer.future.timeout(
        const Duration(seconds: 25),
        onTimeout: () {
          onDone?.call();
          return true;
        },
      );
    } catch (_) {
      onDone?.call();
      if (!completer.isCompleted) completer.complete(false);
      return false;
    }
  }

  void stop() {
    try {
      _speechSynthesis?.cancel();
    } catch (_) {}
  }
}
