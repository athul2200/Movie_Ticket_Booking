import 'dart:typed_data';

Future<Uint8List> readLocalMovieMedia(String path) => Future.error(
  UnsupportedError('Local file access is unavailable on this platform.'),
);
