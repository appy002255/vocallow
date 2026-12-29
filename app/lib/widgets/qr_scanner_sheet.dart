import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/marshmallow_theme.dart';
import 'squishy_tap.dart';

/// Opens a modal camera QR code scanner sheet and returns the scanned raw text,
/// or `null` if cancelled.
Future<String?> showQrScannerSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _QrScannerSheet(),
  );
}

/// Extracts a `VL2:` / share code if [raw] is a Vocallow import URL; otherwise
/// returns [raw] trimmed.
String extractImportPayloadFromScan(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';

  // Match hash-routed URLs like https://.../app/#/home?import=VL2:...
  final hashIdx = trimmed.indexOf('#');
  if (hashIdx >= 0) {
    final fragment = trimmed.substring(hashIdx + 1);
    final fragUri = Uri.tryParse(fragment);
    final importParam = fragUri?.queryParameters['import'];
    if (importParam != null && importParam.trim().isNotEmpty) {
      return importParam.trim();
    }
  }

  // Match standard query URLs like https://.../?import=VL2:...
  final uri = Uri.tryParse(trimmed);
  final importParam = uri?.queryParameters['import'];
  if (importParam != null && importParam.trim().isNotEmpty) {
    return importParam.trim();
  }

  return trimmed;
}

class _QrScannerSheet extends StatefulWidget {
  const _QrScannerSheet();

  @override
  State<_QrScannerSheet> createState() => _QrScannerSheetState();
}

class _QrScannerSheetState extends State<_QrScannerSheet> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
  );
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim() ?? '';
      if (value.isNotEmpty) {
        _handled = true;
        HapticFeedback.mediumImpact();
        _controller.stop();
        if (mounted) {
          Navigator.of(context).pop(value);
        }
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final screenWidth = MediaQuery.of(context).size.width;
    final previewSize = (screenWidth - 72).clamp(220.0, 320.0);

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: theme.bgSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(MarshmallowRadii.sheet),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: theme.borderSubtle,
                borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Text(
                  '掃描 QR Code',
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Semantics(
                  button: true,
                  label: '關閉掃描視窗',
                  child: SquishyTap(
                    pressedScale: 0.90,
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: theme.bgSurfaceSecondary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '×',
                        style: TextStyle(
                          color: theme.textSecondary,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: SizedBox(
                width: previewSize,
                height: previewSize,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    MobileScanner(
                      controller: _controller,
                      onDetect: _onDetect,
                      errorBuilder: (context, error) {
                        return Container(
                          color: theme.bgSurfaceSecondary,
                          padding: const EdgeInsets.all(20),
                          alignment: Alignment.center,
                          child: Text(
                            '無法開啟相機\n請確認已允許相機權限',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: theme.textSecondary,
                              fontSize: 13.5,
                              height: 1.5,
                            ),
                          ),
                        );
                      },
                    ),
                    IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.65),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '對準清單分享 QR Code 即可自動匯入',
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
