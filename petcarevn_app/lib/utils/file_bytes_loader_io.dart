import 'dart:io';
import 'dart:typed_data';

Future<({Uint8List bytes, String fileName, String mimeType})> loadImageFileFromPath(
  String filePath,
) async {
  final file = File(filePath.trim());
  if (!await file.exists()) {
    throw const FileSystemException('Không tìm thấy tệp ảnh theo đường dẫn đã nhập.');
  }
  final bytes = await file.readAsBytes();
  final normalized = file.path.replaceAll('\\', '/');
  final fileName = normalized.split('/').last;
  final lower = fileName.toLowerCase();
  final mimeType = lower.endsWith('.png')
      ? 'image/png'
      : lower.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';
  return (bytes: bytes, fileName: fileName, mimeType: mimeType);
}
