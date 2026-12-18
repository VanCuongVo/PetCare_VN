import 'dart:typed_data';

import 'file_bytes_loader_stub.dart'
    if (dart.library.io) 'file_bytes_loader_io.dart' as impl;

Future<({Uint8List bytes, String fileName, String mimeType})> loadImageFileFromPath(
  String filePath,
) => impl.loadImageFileFromPath(filePath);
