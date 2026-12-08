import 'dart:io';
import 'dart:typed_data';

Future<Uint8List> readLocalMovieMedia(String path) async {
  final cleanPath = path.startsWith('file://')
      ? Uri.parse(path).toFilePath()
      : path;
  final file = File(cleanPath);
  if (!await file.exists()) {
    throw FileSystemException('Selected image no longer exists.', cleanPath);
  }
  return file.readAsBytes();
}
