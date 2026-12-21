import 'dart:convert';
import 'dart:io';

/// Writes a JSON string as the body of a dart:io [HttpClientRequest].
///
/// `request.write(...)` without a content length sends the body with chunked
/// transfer encoding, which Daphne (the backend's ASGI server) reads as an
/// empty body. It also encodes as Latin-1, which breaks non-Latin text such
/// as Bangla. This sends UTF-8 bytes with an explicit Content-Length.
///
/// Call it after setting the other headers, as the last step before close().
void writeJsonBody(HttpClientRequest request, String json) {
  final bytes = utf8.encode(json);
  request.headers.contentType = ContentType.json; // application/json; charset=utf-8
  request.contentLength = bytes.length;
  request.add(bytes);
}
