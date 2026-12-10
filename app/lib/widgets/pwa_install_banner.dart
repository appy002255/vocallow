import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../services/pwa_install_service.dart';
import '../theme/marshmallow_theme.dart';
import 'squishy_tap.dart';

/// Marshmallow Apple-style PWA Install Prompt Banner.
///
/// Automatically adapts copy & actions for:
/// - Android / Desktop Chrome & Edge (`beforeinstallprompt` one-tap install)
/// - iOS Safari (2-step Share -> Add to Home Screen Bottom Sheet)
/// - LINE / IG / FB in-app browsers (prompt to open in Safari / Chrome)
/// - Native / Standalone installed mode (renders empty [SizedBox.shrink])
class PwaInstallBanner extends StatelessWidget {
  const PwaInstallBanner({
    super.key,
    this.overrideStatus,
    this.onDismissOverride,
  });

  /// Optional override for widget tests.
  final PwaInstallStatus? overrideStatus;
  final VoidCallback? onDismissOverride;

  static Future<void> showInstallGuideSheet(
    BuildContext context,
    PwaInstallStatus info,
  ) async {
    if (info.canNativeInstall) {
      final accepted = await PwaInstallService.instance.triggerNativeInstall();
      if (accepted || !context.mounted) return;
    }

    if (!context.mounted) return;
    final theme = context.marshmallow;

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: theme.bgSurfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MarshmallowRadii.sheet),
        ),
      ),
      builder: (sheetCtx) {
        final isInApp = info.isInAppBrowser;
        final isIos = info.isIos;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.borderStrong,
                      borderRadius:
                          BorderRadius.circular(MarshmallowRadii.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: theme.brandSoftBg,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        LucideIcons.smartphone,
                        size: 19,
                        color: theme.brandSoftText,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '安裝到桌面',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (isInApp) ...<Widget>[
                  _GuideStepTile(
                    stepNumber: '1',
                    icon: LucideIcons.externalLink,
                    title: isIos ? '點選選單「以 Safari 開啟」' : '點選選單「以 Chrome 開啟」',
                  ),
                  const SizedBox(height: 10),
                  _GuideStepTile(
                    stepNumber: '2',
                    icon: isIos ? LucideIcons.share : LucideIcons.download,
                    title: isIos ? '點「分享」→「加入主畫面」' : '點「安裝應用程式」',
                  ),
                ] else if (isIos) ...<Widget>[
                  const _GuideStepTile(
                    stepNumber: '1',
                    icon: LucideIcons.share,
                    title: '點 Safari 下方「分享」圖示',
                  ),
                  const SizedBox(height: 10),
                  const _GuideStepTile(
                    stepNumber: '2',
                    icon: LucideIcons.squarePlus,
                    title: '選擇「加入主畫面」→「新增」',
                  ),
                ] else ...<Widget>[
                  const _GuideStepTile(
                    stepNumber: '1',
                    icon: LucideIcons.ellipsisVertical,
                    title: '點選瀏覽器右上角選單或網址列安裝圖示',
                  ),
                  const SizedBox(height: 10),
                  const _GuideStepTile(
                    stepNumber: '2',
                    icon: LucideIcons.download,
                    title: '選擇「安裝應用程式」或「加到主畫面」',
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: SquishyTap(
                    onTap: () => Navigator.of(sheetCtx).pop(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: theme.brandPrimary,
                        borderRadius:
                            BorderRadius.circular(MarshmallowRadii.pill),
                        boxShadow: theme.ctaGlowShadow,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '我知道了',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: theme.brandOnPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (overrideStatus != null) {
      return _buildBannerForStatus(context, overrideStatus!);
    }
    return ValueListenableBuilder<PwaInstallStatus>(
      valueListenable: PwaInstallService.instance.status,
      builder: (context, info, _) => _buildBannerForStatus(context, info),
    );
  }

  Widget _buildBannerForStatus(BuildContext context, PwaInstallStatus info) {
    if (!info.shouldShowBanner) {
      return const SizedBox.shrink();
    }
    final theme = context.marshmallow;

    final String title;
    final String subtitle;
    final String ctaLabel;
    final IconData leadingIcon;

    if (info.isInAppBrowser) {
      title = '以瀏覽器開啟可安裝成 App';
      subtitle = info.isIos ? '切換至 Safari 即可加入主畫面離線使用' : '切換至 Chrome 即可一鍵安裝到桌面';
      ctaLabel = '看步驟';
      leadingIcon = LucideIcons.externalLink;
    } else if (info.canNativeInstall) {
      title = '安裝 GXTRO Vocallow 到桌面';
      subtitle = '全螢幕啟動 · 沒網路也能離線刷 6,166 詞';
      ctaLabel = '立即安裝';
      leadingIcon = LucideIcons.download;
    } else if (info.isIos) {
      title = '加入 iPhone 主畫面';
      subtitle = '點下方「分享」→「加入主畫面」全螢幕離線使用';
      ctaLabel = '看教學';
      leadingIcon = LucideIcons.share;
    } else {
      title = '安裝到桌面離線使用';
      subtitle = '免商店下載，一鍵放到桌面像原生 App';
      ctaLabel = '看教學';
      leadingIcon = LucideIcons.smartphone;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        decoration: BoxDecoration(
          color: theme.brandSoftBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: theme.brandPrimary.withValues(alpha: 0.18),
          ),
          boxShadow: theme.cardShadow,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.bgSurface,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                leadingIcon,
                size: 18,
                color: theme.brandSoftText,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: theme.brandSoftText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.brandSoftText.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SquishyTap(
              onTap: () => showInstallGuideSheet(context, info),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: theme.brandPrimary,
                  borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
                ),
                child: Text(
                  ctaLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: theme.brandOnPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            SquishyTap(
              pressedScale: 0.88,
              onTap: onDismissOverride ??
                  () => PwaInstallService.instance.dismissForDays(7),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  LucideIcons.x,
                  size: 16,
                  color: theme.brandSoftText.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideStepTile extends StatelessWidget {
  const _GuideStepTile({
    required this.stepNumber,
    required this.icon,
    required this.title,
  });

  final String stepNumber;
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: theme.bgSurfaceSecondary,
        borderRadius: BorderRadius.circular(MarshmallowRadii.item),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: theme.brandSoftBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              stepNumber,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: theme.brandSoftText,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, size: 15, color: theme.textPrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
