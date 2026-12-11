import 'dart:js_interop';

@JS('window.__vocallowSetThemeColor')
external JSFunction? get _setThemeColorFn;

String? _lastSyncedHex;

void syncWebThemeColor(String hexColor) {
  if (_lastSyncedHex == hexColor) return;
  _lastSyncedHex = hexColor;
  try {
    _setThemeColorFn?.callAsFunction(null, hexColor.toJS);
  } catch (_) {}
}
