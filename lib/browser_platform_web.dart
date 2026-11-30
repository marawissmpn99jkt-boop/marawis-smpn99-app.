import 'dart:html' as html;
class BrowserPlatform {
  static Stream<Object?> get visibilityChanges => html.document.onVisibilityChange.cast<Object?>();
  static bool get isHidden => html.document.visibilityState == 'hidden';
  static bool get isFullscreen => html.document.fullscreenElement != null;
  static Future<void> enterFullscreen() async { await html.document.documentElement?.requestFullscreen(); }
  static void exitFullscreen() { html.document.exitFullscreen(); }
}
