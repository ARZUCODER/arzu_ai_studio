import '../models/virtual_file.dart';

class CodeParser {
  static List<VirtualFile> extractFiles(String text) {
    final files = <VirtualFile>[];

    final RegExp exp = RegExp(
      r'(?:(?:File|Fayl|Path):\s*)?`?([a-zA-Z0-9_\-\.\/]+\.[a-zA-Z0-9]+)`?\s*\n*```[a-z]*\n([\s\S]*?)\n```',
      multiLine: true,
    );

    final matches = exp.allMatches(text);
    for (final match in matches) {
      final path = match.group(1)?.trim();
      final content = match.group(2)?.trim();
      if (path != null && content != null) {
        files.add(VirtualFile(path: path, content: content));
      }
    }
    return files;
  }
}