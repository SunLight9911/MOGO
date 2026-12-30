/// Compile-time API location. Empty keeps the app in local-only mode.
///
/// Pass `--dart-define=MOGO_API_BASE_URL=https://example.test` at build or
/// run time. No default host is baked into the binary.
abstract final class MogoApiConfig {
  static const String baseUrl = String.fromEnvironment('MOGO_API_BASE_URL');

  /// True when a non-empty base URL was provided.
  static bool isEnabled([String? override]) {
    final value = (override ?? baseUrl).trim();
    return value.isNotEmpty;
  }

  /// Strips a trailing slash so paths can start with `/v1`.
  static String normalize(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
