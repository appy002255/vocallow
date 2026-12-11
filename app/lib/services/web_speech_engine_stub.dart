import 'package:flutter/foundation.dart';

/// Non-web stub for direct browser SpeechSynthesis access.
class WebSpeechEngine {
  const WebSpeechEngine();

  bool get isSupported => false;
  String? get activeVoiceName => null;

  void setPreferredVoiceName(String? name) {}

  Future<List<({String name, String lang})>> listEnglishVoices() async =>
      const <({String name, String lang})>[];

  Future<bool> speak(
    String text, {
    double rate = 0.96,
    VoidCallback? onStart,
    VoidCallback? onDone,
  }) async {
    return false;
  }

  void stop() {}
}
