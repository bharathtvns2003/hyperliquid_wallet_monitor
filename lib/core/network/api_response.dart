class ApiResponse {
  const ApiResponse({
    required this.body,
    required this.statusCode,
    required this.networkMs,
  });

  final String body;
  final int statusCode;
  final int networkMs;
}
