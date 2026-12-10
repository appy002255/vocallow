import 'package:flutter/foundation.dart';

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

/// Non-Web stub: native Android/iOS builds never show the PWA install prompt.
class PwaInstallService {
  PwaInstallService._();
  static final PwaInstallService instance = PwaInstallService._();

  final ValueNotifier<PwaInstallStatus> status =
      ValueNotifier<PwaInstallStatus>(const PwaInstallStatus.unsupported());

  void refresh() {}

  Future<bool> triggerNativeInstall() async => false;

  void dismissForDays([int days = 7]) {}
}
