import 'dart:io';

class AttendanceFileSaver {
  static Future<bool> saveFile({
    required String fileName,
    required String mimeType,
    required List<int> bytes,
  }) async {
    try {
      String? dirPath;
      if (Platform.isWindows) {
        final userProfile = Platform.environment['USERPROFILE'];
        if (userProfile != null) {
          final downloadsDir = Directory('$userProfile\\Downloads');
          if (downloadsDir.existsSync()) {
            dirPath = downloadsDir.path;
          }
        }
      }
      dirPath ??= Directory.current.path;
      final file = File('$dirPath\\$fileName');
      await file.writeAsBytes(bytes);
      return true;
    } catch (_) {
      return false;
    }
  }
}
