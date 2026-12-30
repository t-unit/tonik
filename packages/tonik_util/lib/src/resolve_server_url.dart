/// Resolves a relative [serverUrl] against [baseUrl].
///
/// Absolute URLs are returned unchanged.
String resolveServerUrl(String serverUrl, {required String baseUrl}) {
  final uri = Uri.tryParse(serverUrl);
  // Malformed URLs pass through so that the operation returns an error result.
  if (uri == null || uri.hasScheme) return serverUrl;
  return Uri.tryParse(baseUrl)?.resolveUri(uri).toString() ?? baseUrl;
}
