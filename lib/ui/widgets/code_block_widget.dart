import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_highlighter/flutter_highlighter.dart';
import 'package:flutter_highlighter/themes/atom-one-dark.dart';
import '../../providers/settings_provider.dart';

class CodeBlockWidget extends ConsumerStatefulWidget {
  final String code;
  final String language;

  const CodeBlockWidget({super.key, required this.code, required this.language});

  @override
  ConsumerState<CodeBlockWidget> createState() => _CodeBlockWidgetState();
}

class _CodeBlockWidgetState extends ConsumerState<CodeBlockWidget> {
  bool _isCopied = false;
  bool? _isCollapsed;

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: widget.code));
    setState(() => _isCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final globalExpand = ref.watch(settingsProvider).expandAllCodeBlocks;
    final isExpanded = !(_isCollapsed ?? !globalExpand);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1F20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3C4043)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _isCollapsed = isExpanded),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                        isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
                        size: 18,
                        color: const Color(0xFFC4C7C5)
                    ),
                    const SizedBox(width: 8),
                    Text(
                        widget.language.isEmpty ? 'code' : widget.language,
                        style: const TextStyle(color: Color(0xFFC4C7C5), fontSize: 12, fontWeight: FontWeight.bold)
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _copyToClipboard,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isCopied ? Icons.check : Icons.copy,
                              size: 14,
                              color: _isCopied ? Colors.greenAccent : const Color(0xFFC4C7C5),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _isCopied ? 'Copied!' : 'Copy',
                              style: TextStyle(color: _isCopied ? Colors.greenAccent : const Color(0xFFC4C7C5), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState: isExpanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            firstChild: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
              child: Container(
                width: double.infinity,
                color: const Color(0xFF282C34),
                padding: const EdgeInsets.all(16),
                child: HighlightView(
                  widget.code,
                  language: widget.language.isEmpty ? 'plaintext' : widget.language,
                  theme: atomOneDarkTheme,
                  textStyle: const TextStyle(fontFamily: 'monospace', fontSize: 14, height: 1.5),
                ),
              ),
            ),
            secondChild: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFF282C34),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: const Text('... Code collapsed ...', style: TextStyle(color: Colors.grey, fontSize: 12, fontStyle: FontStyle.italic)),
            ),
          ),
        ],
      ),
    );
  }
}