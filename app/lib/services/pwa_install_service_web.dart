import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';

@JS('__vocallowPwaInfo')
external JSString? _jsVocallowPwaInfo();

@JS('__vocallowTriggerInstall')
external JSPromise<JSString>? _jsVocallowTriggerInstall();

@JS('localStorage.getItem')
external JSString? _lsGetItem(JSString key);

@JS('localStorage.setItem')
external void _lsSetItem(JSString key, JSString value);

@JS('window.addEventListener')
external void _windowAddEventListener(JSString type, JSFunction listener);

/// Immutable snapshot of the current browser/PWA installation capability.
@immutable
class PwaInstallStatus {
  const PwaInstallStatus({
    required this.isWeb,
    required this.isStandalone,
    required this.isIos,
    required this.isIosSafari,
    required this.isInAppBrowser,
    required this.canNativeInstall,
    required this.isDismissedRecently,
  });

  const PwaInstallStatus.unsupported()
      : isWeb = false,
        isStandalone = true,
        isIos = false,
        isIosSafari = false,
        isInAppBrowser = false,
        canNativeInstall = false,
        isDismissedRecently = true;

  final bool isWeb;
  final bool isStandalone;
  final bool isIos;
  final bool isIosSafari;
  final bool isInAppBrowser;
  final bool canNativeInstall;
  final bool isDismissedRecently;

  /// True when the automatic Home Screen banner should be displayed.
  bool get shouldShowBanner =>
      isWeb && !isStandalone && !isDismissedRecently;

  /// True when the manual Settings entry should be displayed.
  bool get shouldShowSettingsEntry => isWeb && !isStandalone;
}

/// Web implementation backed by the JS bridge in `app/web/index.html`.
class PwaInstallService {
  PwaInstallService._() {
    refresh();
    try {
      _windowAddEventListener(
        'vocallow-pwa-changed'.toJS,
        (() => refresh()).toJS,
      );
    } catch (_) {
      // Ignore if running in a restricted JS host.
    }
  }

  static final PwaInstallService instance = PwaInstallService._();
  static const String _dismissKey = 'gxtro_vocallow_pwa_dismiss_until';

  final ValueNotifier<PwaInstallStatus> status =
      ValueNotifier<PwaInstallStatus>(const PwaInstallStatus.unsupported());

  void refresh() {
    try {
      final raw = _jsVocallowPwaInfo()?.toDart;
      if (raw == null || raw.isEmpty) {
        status.value = const PwaInstallStatus.unsupported();
        return;
      }
      final map = jsonDecode(raw) as Map<String, dynamic>;
      status.value = PwaInstallStatus(
        isWeb: true,
        isStandalone: map['isStandalone'] == true,
        isIos: map['isIos'] == true,
        isIosSafari: map['isIosSafari'] == true,
        isInAppBrowser: map['isInAppBrowser'] == true,
        canNativeInstall: map['canNativeInstall'] == true,
        isDismissedRecently: _isDismissed(),
      );
    } catch (_) {
      status.value = const PwaInstallStatus.unsupported();
    }
  }

  Future<bool> triggerNativeInstall() async {
    try {
      final promise = _jsVocallowTriggerInstall();
      if (promise == null) return false;
      final result = (await promise.toDart).toDart;
      refresh();
      return result == 'accepted';
    } catch (_) {
      return false;
    }
  }

  void dismissForDays([int days = 7]) {
    try {
      final until = DateTime.now()
          .add(Duration(days: days))
          .millisecondsSinceEpoch
          .toString();
      _lsSetItem(_dismissKey.toJS, until.toJS);
    } catch (_) {
      // Ignore storage errors in private mode.
    }
    refresh();
  }

  bool _isDismissed() {
    try {
      final raw = _lsGetItem(_dismissKey.toJS)?.toDart;
      if (raw == null || raw.isEmpty) return false;
      final untilMs = int.tryParse(raw);
      if (untilMs == null) return false;
      return DateTime.now().millisecondsSinceEpoch < untilMs;
    } catch (_) {
      return false;
    }
  }
}
