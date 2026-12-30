/// Failure from the MOGO HTTP API or from the network under it.
class MogoApiException implements Exception {
  const MogoApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.offline = false,
  });

  factory MogoApiException.offline([String? detail]) {
    return MogoApiException(message: detail ?? 'network', offline: true);
  }

  factory MogoApiException.http({
    required int statusCode,
    String? code,
    String? message,
  }) {
    return MogoApiException(
      statusCode: statusCode,
      code: code,
      message: message ?? 'HTTP $statusCode',
    );
  }

  final String message;
  final int? statusCode;
  final String? code;
  final bool offline;

  bool get unauthorized => statusCode == 401;

  @override
  String toString() => 'MogoApiException($statusCode, $code, $message)';
}
