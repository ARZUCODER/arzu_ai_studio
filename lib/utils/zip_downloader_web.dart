// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'package:archive/archive.dart';
import '../models/virtual_file.dart';

Future<String> createZip(List<VirtualFile> files, String projectName) async {
  final archive = Archive();
  for (final file in files) {
    final bytes = file.content.codeUnits;
    archive.addFile(ArchiveFile(file.path, bytes.length, bytes));
  }
  final zipData = ZipEncoder().encode(archive);
  if (zipData == null) return 'Failed to create ZIP';

  final blob = html.Blob([zipData], 'application/zip');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final timestamp = DateTime.now().millisecondsSinceEpoch;

  final safeName = projectName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase();

  // ignore: unsafe_html
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', '${safeName}_$timestamp.zip');
  html.document.body!.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);

  return 'Downloaded to browser';
}