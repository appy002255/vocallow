/// Non-web stub for HTML5 Audio playback.
class WebAudioPlayer {
  const WebAudioPlayer();

  Future<bool> playUrl(
    String url, {
    Duration startTimeout = const Duration(milliseconds: 1800),
  }) async {
    return false;
  }

  void stop() {}
}
