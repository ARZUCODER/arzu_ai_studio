import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/virtual_file.dart';
import '../utils/code_parser.dart';
import 'chat_provider.dart';
import '../models/message.dart';

final fileExplorerProvider = Provider<List<VirtualFile>>((ref) {
  final messages = ref.watch(chatProvider);
  final allFiles = <VirtualFile>[];

  for (final msg in messages) {
    if (msg.role == MessageRole.ai) {
      final extracted = CodeParser.extractFiles(msg.text);
      allFiles.addAll(extracted);
    }
  }

  final uniqueFiles = <String, VirtualFile>{};
  for (final file in allFiles) {
    uniqueFiles[file.path] = file;
  }

  return uniqueFiles.values.toList();
});