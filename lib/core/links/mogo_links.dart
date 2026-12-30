import 'package:url_launcher/url_launcher.dart';

/// Opens an http or https address in the system browser.
///
/// Tests replace [open] so a tap does not leave the widget tree. A failed
/// launch returns false instead of throwing.
abstract final class MogoLinks {
  static Future<bool> Function(Uri uri) open = launch;

  static Future<bool> launch(Uri uri) async {
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return false;
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Parses [raw] and opens it. Blank or invalid values return false.
  static Future<bool> openRaw(String? raw) async {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) {
      return false;
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) {
      return false;
    }
    return open(uri);
  }
}
