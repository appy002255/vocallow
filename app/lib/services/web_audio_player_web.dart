import 'dart:async';
import 'dart:js_interop';

@JS('Audio')
extension type _JsAudio._(JSObject _) implements JSObject {
  external factory _JsAudio([JSString? url]);

  external set src(JSString value);
  external set preload(JSString value);
  external set volume(JSNumber value);
  external set currentTime(JSNumber value);
  external set onplaying(JSFunction? handler);
  external set onended(JSFunction? handler);
  external set onerror(JSFunction? handler);

  external JSPromise<JSAny?> play();
  external void pause();
}

/// Lightweight HTML5 `<audio>` player for Web PWA human dictionary pronunciation.
///
/// Plays a remote audio URL directly via browser `<audio>` (no CORS fetch
/// required) and resolves `true` when playback finishes cleanly, or `false` if
/// offline / blocked / timed out so the caller can seamlessly fall back to TTS.
class WebAudioPlayer {
  _JsAudio? _active;
  Completer<bool>? _activeCompleter;

  Future<bool> playUrl(
    String url, {
    Duration startTimeout = const Duration(milliseconds: 1800),
  }) async {
    stop();

    final completer = Completer<bool>();
    _activeCompleter = completer;

    try {
      final audio = _JsAudio(url.toJS);
      _active = audio;
      audio.preload = 'auto'.toJS;
      audio.volume = 1.0.toJS;

      var started = false;

      final timer = Timer(startTimeout, () {
        if (!started && !completer.isCompleted) {
          _cleanupAudio(audio);
          completer.complete(false);
        }
      });

      audio.onplaying = (() {
        started = true;
        timer.cancel();
      }).toJS;

      audio.onended = (() {
        timer.cancel();
        _cleanupAudio(audio);
        if (!completer.isCompleted) {
          completer.complete(true);
        }
      }).toJS;

      audio.onerror = (() {
        timer.cancel();
        _cleanupAudio(audio);
        if (!completer.isCompleted) {
          completer.complete(false);
        }
      }).toJS;

      try {
        await audio.play().toDart;
      } catch (_) {
        timer.cancel();
        _cleanupAudio(audio);
        if (!completer.isCompleted) {
          completer.complete(false);
        }
      }

      return await completer.future;
    } catch (_) {
      if (!completer.isCompleted) {
        completer.complete(false);
      }
      return false;
    }
  }

  void _cleanupAudio(_JsAudio audio) {
    try {
      audio.onplaying = null;
      audio.onended = null;
      audio.onerror = null;
      audio.pause();
    } catch (_) {}
    if (identical(_active, audio)) {
      _active = null;
    }
  }

  void stop() {
    final current = _active;
    if (current != null) {
      _cleanupAudio(current);
    }
    final pending = _activeCompleter;
    if (pending != null && !pending.isCompleted) {
      pending.complete(false);
    }
    _activeCompleter = null;
  }
}
