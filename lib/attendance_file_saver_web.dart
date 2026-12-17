import 'dart:convert';
import 'dart:js_interop';

@JS('window._downloadFile')
external JSBoolean? _downloadFile(JSString fileName, JSString mimeType, JSString base64Content);

@JS('window.open')
external void _windowOpen(JSString url, JSString target);

class AttendanceFileSaver {
  static Future<bool> saveFile({
    required String fileName,
    required String mimeType,
    required List<int> bytes,
  }) async {
    try {
      final base64Content = base64Encode(bytes);
      final res = _downloadFile(fileName.toJS, mimeType.toJS, base64Content.toJS);
      if (res?.toDart == true) {
        return true;
      }
      _windowOpen('data:$mimeType;base64,$base64Content'.toJS, '_blank'.toJS);
      return true;
    } catch (_) {
      return false;
    }
  }
}
