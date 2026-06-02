import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:cross_file/cross_file.dart';
import '../../providers/chat_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/usage_provider.dart';
import '../../models/message.dart';

// Riverpod holatlari - ekran o'zgarishida ham matnni/fayllarni saqlab qoladi
final draftTextProvider = StateProvider<String>((ref) => '');
final draftFilesProvider = StateProvider<List<_AttachedFile>>((ref) => []);

enum _FileCategory { text, image, pdf, audio, video, link, unsupported }

class _AttachedFile {
  final String name;
  final _FileCategory category;
  final String? textContent;
  final Uint8List? bytes;
  final String? mimeType;
  final String? url;
  final int tokenCount;

  const _AttachedFile._({
    required this.name,
    required this.category,
    this.textContent,
    this.bytes,
    this.mimeType,
    this.url,
    required this.tokenCount,
  });

  factory _AttachedFile.text(String name, String content) =>
      _AttachedFile._(name: name, category: _FileCategory.text, textContent: content, tokenCount: content.length ~/ 4);

  factory _AttachedFile.binary(String name, _FileCategory cat, Uint8List bytes, String mime) {
    int tokens = 258;
    if (cat == _FileCategory.video) tokens = (bytes.length ~/ 100000).clamp(260, 5000);
    if (cat == _FileCategory.pdf) tokens = (bytes.length ~/ 50000).clamp(100, 2000);
    return _AttachedFile._(name: name, category: cat, bytes: bytes, mimeType: mime, tokenCount: tokens);
  }

  factory _AttachedFile.link(String url) {
    final isYt = url.contains('youtube.com') || url.contains('youtu.be');
    final name = isYt ? 'YouTube Video' : 'Link';
    return _AttachedFile._(name: name, category: _FileCategory.link, url: url, tokenCount: url.length ~/ 4);
  }

  static _FileCategory detect(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    if (_textExts.contains(ext)) return _FileCategory.text;
    if (_imageExts.contains(ext)) return _FileCategory.image;
    if (ext == 'pdf') return _FileCategory.pdf;
    if (_audioExts.contains(ext)) return _FileCategory.audio;
    if (_videoExts.contains(ext)) return _FileCategory.video;
    return _FileCategory.unsupported;
  }

  static String? mime(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    const map = {
      'jpg': 'image/jpeg',  'jpeg': 'image/jpeg', 'png': 'image/png',
      'gif': 'image/gif',   'webp': 'image/webp', 'bmp': 'image/bmp',
      'pdf': 'application/pdf',
      'mp3': 'audio/mpeg',  'wav': 'audio/wav',   'm4a': 'audio/mp4',
      'aac': 'audio/aac',   'ogg': 'audio/ogg',
      'mp4': 'video/mp4',   'mov': 'video/quicktime',
      'webm': 'video/webm', 'avi': 'video/x-msvideo',
    };
    return map[ext];
  }

  static const _textExts = {
    'txt','md','markdown','csv','json','yaml','yml','toml','xml','html','htm',
    'css','scss','less','dart','js','ts','jsx','tsx','py','go','rs','java',
    'kt','swift','sh','bash','zsh','fish','ini','env','log','sql','graphql',
    'proto','gradle','rb','php','c','cpp','h','hpp','cs','r','scala','clj',
    'ex','exs','tf','vue','svelte','astro','lock','gitignore','dockerfile',
  };
  static const _imageExts = {'jpg','jpeg','png','gif','webp','bmp'};
  static const _audioExts = {'mp3','wav','m4a','aac','ogg','flac'};
  static const _videoExts = {'mp4','mov','avi','mkv','webm'};

  static const int maxBinaryBytes = 4 * 1024 * 1024;

  IconData get icon {
    switch (category) {
      case _FileCategory.image:   return Icons.image_outlined;
      case _FileCategory.pdf:     return Icons.picture_as_pdf_outlined;
      case _FileCategory.audio:   return Icons.audio_file_outlined;
      case _FileCategory.video:   return Icons.video_file_outlined;
      case _FileCategory.link:    return url != null && (url!.contains('youtube.com') || url!.contains('youtu.be')) ? Icons.play_circle_fill : Icons.link;
      case _FileCategory.text:
        final ext = name.split('.').last.toLowerCase();
        if ({'dart','js','ts','py','go','rs','java','kt','swift','c','cpp','cs'}.contains(ext)) {
          return Icons.code;
        }
        if ({'json','yaml','toml','xml'}.contains(ext)) return Icons.data_object;
        return Icons.text_snippet_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Color get chipColor {
    switch (category) {
      case _FileCategory.image:  return const Color(0xFF34A853);
      case _FileCategory.pdf:    return const Color(0xFFEA4335);
      case _FileCategory.audio:  return const Color(0xFF9C27B0);
      case _FileCategory.video:  return const Color(0xFFFF6D00);
      case _FileCategory.link:   return const Color(0xFFEA4335);
      default:                   return const Color(0xFF4285F4);
    }
  }

  String get shortName {
    final n = name;
    return n.length > 18 ? '${n.substring(0, 16)}…' : n;
  }
}

class ChatInputField extends ConsumerStatefulWidget {
  final bool isMobile;
  const ChatInputField({super.key, required this.isMobile});

  @override
  ConsumerState<ChatInputField> createState() => _ChatInputFieldState();
}

class _ChatInputFieldState extends ConsumerState<ChatInputField> {
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(draftTextProvider));

    _controller.addListener(() {
      ref.read(draftTextProvider.notifier).state = _controller.text;
      _updateTokens();
    });

    _focusNode.onKeyEvent = (node, event) {
      if (event is KeyDownEvent) {
        final isCmdOrCtrl = HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.controlLeft) ||
            HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.controlRight) ||
            HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.metaLeft) ||
            HardwareKeyboard.instance.logicalKeysPressed.contains(LogicalKeyboardKey.metaRight);
        if (isCmdOrCtrl && event.logicalKey == LogicalKeyboardKey.keyV) {
          _handlePaste();
          return KeyEventResult.ignored;
        }
      }
      return KeyEventResult.ignored;
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.isMobile) _focusNode.requestFocus();
      _updateTokens();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _updateTokens() {
    int count = _controller.text.isEmpty ? 0 : (_controller.text.length / 3.5).ceil();
    final currentFiles = ref.read(draftFilesProvider);
    for(var f in currentFiles) count += f.tokenCount;

    Future.microtask(() {
      if (mounted) ref.read(promptTokenCountProvider.notifier).state = count;
    });
  }

  void _addFile(String name, Uint8List bytes) {
    final cat = _AttachedFile.detect(name);
    _AttachedFile newFile;

    if (cat == _FileCategory.text) {
      final content = utf8.decode(bytes, allowMalformed: true);
      newFile = _AttachedFile.text(name, content);
    } else if (cat == _FileCategory.unsupported) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name: qabul qilinmaydigan tur')),
      );
      return;
    } else {
      if (bytes.length > _AttachedFile.maxBinaryBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$name: hajmi juda katta (maks 4 MB)')),
        );
        return;
      }
      final mimeType = _AttachedFile.mime(name) ?? 'application/octet-stream';
      newFile = _AttachedFile.binary(name, cat, bytes, mimeType);
    }

    final currentFiles = ref.read(draftFilesProvider);
    ref.read(draftFilesProvider.notifier).state = [...currentFiles, newFile];
    _updateTokens();
  }

  void _addLink(String url) {
    final currentFiles = ref.read(draftFilesProvider);
    ref.read(draftFilesProvider.notifier).state = [...currentFiles, _AttachedFile.link(url)];
    _updateTokens();
  }

  Future<void> _handlePaste() async {
    try {
      final text = await Pasteboard.text;
      if (text != null && text.trim().isNotEmpty) {
        final urlRegex = RegExp(r'^(https?:\/\/)?([\da-z\.-]+)\.([a-z\.]{2,6})([\/\w \.-]*)*\/?$');
        if (urlRegex.hasMatch(text.trim())) {
          _addLink(text.trim());
          return;
        }
      }

      final imageBytes = await Pasteboard.image;
      if (imageBytes != null) {
        final fileName = 'pasted_image_${DateTime.now().millisecondsSinceEpoch}.png';
        _addFile(fileName, imageBytes);
      }

      final files = await Pasteboard.files();
      if (files.isNotEmpty) {
        for (final path in files) {
          final xfile = XFile(path);
          final bytes = await xfile.readAsBytes();
          _addFile(xfile.name, bytes);
        }
      }
    } catch (e) {
      debugPrint('Paste error: $e');
    }
  }

  void _send() {
    final rawText = _controller.text.trim();
    final currentFiles = ref.read(draftFilesProvider);

    final textFiles  = currentFiles.where((f) => f.category == _FileCategory.text).toList();
    final links      = currentFiles.where((f) => f.category == _FileCategory.link).toList();
    final binaries   = currentFiles.where((f) =>
    f.category == _FileCategory.image ||
        f.category == _FileCategory.pdf   ||
        f.category == _FileCategory.audio ||
        f.category == _FileCategory.video
    ).toList();
    final unsupported = currentFiles.where((f) => f.category == _FileCategory.unsupported).toList();

    if (currentFiles.isEmpty && rawText.isEmpty) return;

    String aiText = rawText;
    if (textFiles.isNotEmpty) {
      final ctx = textFiles.map((f) => 'File: ${f.name}\n```\n${f.textContent}\n```').join('\n\n');
      aiText = rawText.isEmpty ? '$ctx\n\nFayllarni tahlil qilib savollarga javob ber.' : '$ctx\n\n$rawText';
    }
    if (links.isNotEmpty) {
      final ctx = links.map((l) => 'Link: ${l.url}').join('\n');
      aiText = '$ctx\n\n$aiText';
    }

    if (unsupported.isNotEmpty) {
      final names = unsupported.map((f) => f.name).join(', ');
      aiText += '\n\n⚠️ Note: The following files could not be processed: $names';
    }

    final chatAttachments = currentFiles.map((f) => ChatAttachment(
      name: f.name,
      category: f.category.name,
      bytes: f.bytes,
      url: f.url,
    )).toList();

    if (aiText.trim().isEmpty && binaries.isEmpty) return;

    if (binaries.isEmpty) {
      ref.read(chatProvider.notifier).sendMessage(rawText, aiText: aiText, attachments: chatAttachments);
    } else {
      final binaryParts = binaries.map((f) => (mimeType: f.mimeType!, bytes: f.bytes!)).toList();
      ref.read(chatProvider.notifier).sendMessageRich(
        displayText: rawText,
        aiText: aiText,
        attachments: chatAttachments,
        binaryFiles: binaryParts,
      );
    }

    _controller.clear();
    ref.read(draftTextProvider.notifier).state = '';
    ref.read(draftFilesProvider.notifier).state = [];
    _updateTokens();
  }

  void _stop() => ref.read(chatProvider.notifier).stopGeneration();

  Future<void> _pickFile() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
        allowMultiple: true,
      );
      if (result == null || result.files.isEmpty) return;

      for (final picked in result.files) {
        final bytes = picked.bytes;
        if (bytes == null) continue;
        _addFile(picked.name, bytes);
      }

      if (!widget.isMobile) _focusNode.requestFocus();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('File error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(isLoadingProvider);
    final usage = ref.watch(usageProvider);
    final t = ref.watch(currentThemeProvider);
    final isTyping = ref.watch(isTypingProvider);
    final files = ref.watch(draftFilesProvider);

    ref.listen<bool>(isLoadingProvider, (prev, next) {
      if (prev == true && next == false && mounted && !widget.isMobile) {
        Future.delayed(const Duration(milliseconds: 50), () {
          if (mounted) _focusNode.requestFocus();
        });
      }
    });

    final limitReached = usage.initialized && !usage.canSend;
    final bottomPad = widget.isMobile
        ? (MediaQuery.of(context).padding.bottom + 12.0)
        : 24.0;

    return DropTarget(
      onDragDone: (detail) async {
        for (final file in detail.files) {
          final bytes = await file.readAsBytes();
          _addFile(file.name, bytes);
        }
      },
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      child: Container(
        color: t.bg,
        padding: EdgeInsets.only(
          left: widget.isMobile ? 10 : 24,
          right: widget.isMobile ? 10 : 24,
          bottom: bottomPad,
          top: 8,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: _isDragging ? t.primary.withValues(alpha: 0.05) : t.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: limitReached
                  ? Colors.orange.withValues(alpha: 0.6)
                  : _isDragging
                  ? t.primary
                  : isLoading
                  ? t.primary.withValues(alpha: 0.5)
                  : t.border,
              width: (isLoading || _isDragging) ? 1.5 : 1.0,
            ),
            boxShadow: (isLoading || _isDragging)
                ? [BoxShadow(color: t.primary.withValues(alpha: 0.12), blurRadius: 18, spreadRadius: 2)]
                : [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (files.isNotEmpty) _buildFileChips(files, t),
              if (limitReached)
                _buildLimitBanner(t)
              else
                _buildTextField(isLoading, isTyping, files.isNotEmpty, t),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    if (!limitReached)
                      Expanded(child: _buildUsageInfo(usage, t))
                    else
                      const Spacer(),
                    _buildActions(isLoading, isTyping, limitReached, t),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(bool isLoading, bool isTyping, bool hasFiles, AppThemeColors t) {
    final field = TextField(
      controller: _controller,
      focusNode: _focusNode,
      maxLines: widget.isMobile ? 4 : 6,
      minLines: 1,
      textInputAction: widget.isMobile
          ? TextInputAction.send
          : TextInputAction.newline,
      keyboardType: widget.isMobile
          ? TextInputType.multiline
          : TextInputType.multiline,
      style: GoogleFonts.inter(color: t.textPrimary, fontSize: 15),
      decoration: InputDecoration(
        hintText: hasFiles
            ? 'Fayllar bo\'yicha savolingiz...'
            : isLoading || isTyping
            ? 'Kuting...'
            : widget.isMobile
            ? 'Savolingizni yozing...'
            : 'Yozishni boshlang yoki rasm/faylni tashlang (Ctrl+V)...',
        hintStyle: GoogleFonts.inter(color: t.textTertiary, fontSize: 15),
        border: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
      ),
      onSubmitted: (_) {
        if (!isLoading && !isTyping) _send();
      },
    );

    if (widget.isMobile) {
      return Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, top: 14),
        child: field,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 14),
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): () {
            if (!isLoading && !isTyping) _send();
          },
          const SingleActivator(LogicalKeyboardKey.numpadEnter): () {
            if (!isLoading && !isTyping) _send();
          },
        },
        child: field,
      ),
    );
  }

  Widget _buildFileChips(List<_AttachedFile> files, AppThemeColors t) {
    return Container(
      height: 58,
      padding: const EdgeInsets.only(left: 12, right: 12, top: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: files.length,
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _FileChip(
            file: files[i],
            themeColors: t,
            onRemove: () {
              final currentFiles = ref.read(draftFilesProvider).toList();
              currentFiles.removeAt(i);
              ref.read(draftFilesProvider.notifier).state = currentFiles;
              _updateTokens();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLimitBanner(AppThemeColors t) {
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, top: 14, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.bolt, color: Colors.orange, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Kunlik limit tugadi. Promo kod kiriting.',
              style: GoogleFonts.inter(color: Colors.orange, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsageInfo(UsageState usage, AppThemeColors t) {
    if (!usage.initialized) return const SizedBox.shrink();

    if (usage.isPremium && usage.isUnlimited) {
      final isDark = t.id == 'dark';
      return Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: isDark ? t.surface2 : null,
            gradient: isDark
                ? null
                : const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)]),
            borderRadius: BorderRadius.circular(20),
            border: isDark ? Border.all(color: t.border) : null,
          ),
          child: Text('Premium',
              style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: isDark ? FontWeight.w500 : FontWeight.bold,
                  color: isDark ? t.textSecondary : const Color(0xFF1A1000))),
        ),
        const SizedBox(width: 6),
        Text('Cheksiz', style: GoogleFonts.inter(fontSize: 11, color: t.textTertiary)),
      ]);
    }

    final remaining = usage.remaining;
    final isLow = remaining <= 3;
    final color = isLow ? Colors.orange : t.textTertiary;

    return Row(children: [
      Icon(Icons.bolt, size: 12, color: color),
      const SizedBox(width: 4),
      Text('$remaining/${usage.dailyLimit} qoldi',
          style: GoogleFonts.inter(fontSize: 11, color: color)),
    ]);
  }

  Widget _buildActions(bool isLoading, bool isTyping, bool limitReached, AppThemeColors t) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!limitReached) ...[
          _iconBtn(Icons.add_circle_outline, _pickFile, t),
          const SizedBox(width: 4),
        ],
        _buildRunStop(isLoading, isTyping, limitReached, t),
      ],
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onPressed, AppThemeColors t) {
    return IconButton(
      icon: Icon(icon, color: t.textSecondary, size: 20),
      onPressed: onPressed,
      style: IconButton.styleFrom(padding: const EdgeInsets.all(6), minimumSize: const Size(34, 34)),
    );
  }

  Widget _buildRunStop(bool isLoading, bool isTyping, bool limitReached, AppThemeColors t) {
    final hPad = EdgeInsets.symmetric(
      horizontal: widget.isMobile ? 12 : 18,
      vertical: widget.isMobile ? 9 : 11,
    );

    if (isTyping || isLoading) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: t.surface2,
          foregroundColor: t.textPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: hPad,
        ),
        onPressed: _stop,
        icon: const Icon(Icons.stop_rounded, size: 16),
        label: Text('Stop', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
      );
    }

    if (limitReached) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.orange,
          side: BorderSide(color: Colors.orange.withValues(alpha: 0.5)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: hPad,
        ),
        onPressed: null,
        icon: const Icon(Icons.lock_outline, size: 15),
        label: Text('Limit reached', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500)),
      );
    }

    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: t.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: hPad,
      ),
      onPressed: _send,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!widget.isMobile) ...[
            Text('Yuborish', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
          ],
          const Icon(Icons.send_rounded, size: 15),
        ],
      ),
    );
  }
}

class _FileChip extends StatefulWidget {
  final _AttachedFile file;
  final AppThemeColors themeColors;
  final VoidCallback onRemove;

  const _FileChip({
    required this.file,
    required this.themeColors,
    required this.onRemove,
  });

  @override
  State<_FileChip> createState() => _FileChipState();
}

class _FileChipState extends State<_FileChip> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() => _loaded = true);
        _ctrl.stop();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _showPreview() {
    if (widget.file.category == _FileCategory.image && widget.file.bytes != null) {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              InteractiveViewer(
                child: Image.memory(widget.file.bytes!),
              ),
              Positioned(
                top: 10, right: 10,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (widget.file.category == _FileCategory.text) {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: widget.themeColors.surface,
          child: Container(
            padding: const EdgeInsets.all(16),
            width: 600, height: 400,
            child: SingleChildScrollView(
              child: Text(
                widget.file.textContent ?? '',
                style: GoogleFonts.inter(color: widget.themeColors.textPrimary, fontSize: 13),
              ),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _loaded ? _buildReady() : _buildLoading(),
    );
  }

  Widget _buildLoading() {
    return AnimatedBuilder(
      animation: _ctrl,
      key: const ValueKey('loading'),
      builder: (_, __) {
        final v = _ctrl.value;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: const [
                Color(0xFF1A5C32), Color(0xFF34A853),
                Color(0xFFFBBC05), Color(0xFF34A853), Color(0xFF1A5C32),
              ],
              stops: [
                (v - 0.5).clamp(0.0, 1.0), (v - 0.25).clamp(0.0, 1.0),
                v.clamp(0.0, 1.0), (v + 0.25).clamp(0.0, 1.0), (v + 0.5).clamp(0.0, 1.0),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 10, height: 10,
                child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Text(widget.file.shortName,
                  style: GoogleFonts.inter(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReady() {
    final t = widget.themeColors;
    final chipColor = widget.file.chipColor;
    return GestureDetector(
      key: const ValueKey('ready'),
      onTap: _showPreview,
      child: Container(
        padding: const EdgeInsets.only(left: 6, right: 10, top: 4, bottom: 4),
        decoration: BoxDecoration(
          color: chipColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: chipColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.file.category == _FileCategory.image && widget.file.bytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.memory(widget.file.bytes!, width: 26, height: 26, fit: BoxFit.cover),
              )
            else
              Container(
                width: 26, height: 26,
                decoration: BoxDecoration(color: chipColor.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
                child: Icon(widget.file.icon, size: 14, color: chipColor),
              ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(widget.file.shortName, style: GoogleFonts.inter(color: t.textPrimary, fontSize: 11, fontWeight: FontWeight.w500)),
                Text('${widget.file.tokenCount} tokens', style: GoogleFonts.inter(color: t.textTertiary, fontSize: 9)),
              ],
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: widget.onRemove,
              child: Icon(Icons.close, size: 14, color: t.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}