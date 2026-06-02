import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import 'code_block_widget.dart';

class CodeElementBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    String language = 'text';

    if (element.attributes.containsKey('class')) {
      String className = element.attributes['class']!;
      language = className.replaceFirst('language-', '');
    }

    final code = element.textContent;

    if (!code.contains('\n')) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFF282C34),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF3C4043)),
        ),
        child: Text(
          code,
          style: const TextStyle(fontFamily: 'monospace', color: Color(0xFFE3E3E3), fontSize: 13),
        ),
      );
    }

    return CodeBlockWidget(code: code, language: language);
  }
}