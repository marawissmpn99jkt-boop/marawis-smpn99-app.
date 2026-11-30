import 'dart:async';
class BrowserPlatform {
  static Stream<Object?> get visibilityChanges => const Stream<Object?>.empty();
  static bool get isHidden => false;
  static bool get isFullscreen => false;
  static Future<void> enterFullscreen() async {}
  static void exitFullscreen() {}
}
