import 'dart:io';
import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';
import '../models/virtual_file.dart';

Future<String> createZip(List<VirtualFile> files, String projectName) async {
  final archive = Archive();
  for (final file in files) {
    final bytes = file.content.codeUnits;
    archive.addFile(ArchiveFile(file.path, bytes.length, bytes));
  }
  final zipData = ZipEncoder().encode(archive);
  if (zipData == null) return 'Failed to create ZIP';

  final dir = await getDownloadsDirectory() ??
      await getApplicationDocumentsDirectory();
  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final safeName = projectName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase();
  final zipPath = '${dir.path}/${safeName}_$timestamp.zip';

  await File(zipPath).writeAsBytes(zipData);
  return zipPath;
}