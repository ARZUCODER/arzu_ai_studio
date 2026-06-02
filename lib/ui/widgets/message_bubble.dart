import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/chat_provider.dart';
import 'code_element_builder.dart';

class MessageBubble extends ConsumerWidget {
  final Message message;
  final bool isLast;
  const MessageBubble({super.key, required this.message, this.isLast = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUser = message.role == MessageRole.user;
    final user = ref.watch(authStateProvider).valueOrNull;
    final t = ref.watch(currentThemeProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isUser) ...[
            _buildAiAvatar(t),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isUser ? t.userBubble : Colors.transparent,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(isUser ? 16 : 4),
                      topRight: Radius.circular(isUser ? 4 : 16),
                      bottomLeft: const Radius.circular(16),
                      bottomRight: const Radius.circular(16),
                    ),
                    border: isUser
                        ? Border.all(color: t.userBubbleBorder)
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      if (message.attachments.isNotEmpty) ...[
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: message.attachments.map((a) => _buildAttachmentChip(context, a, t)).toList(),
                        ),
                        if (message.text.isNotEmpty) const SizedBox(height: 12),
                      ],
                      if (message.text.isNotEmpty)
                        MarkdownBody(
                          data: message.text,
                          selectable: true,
                          styleSheet: MarkdownStyleSheet(
                            p: GoogleFonts.inter(
                              color: t.textPrimary,
                              fontSize: 15,
                              height: 1.6,
                            ),
                            code: const TextStyle(backgroundColor: Colors.transparent),
                            strong: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            em: GoogleFonts.inter(
                              color: t.textPrimary,
                              fontStyle: FontStyle.italic,
                            ),
                            blockquote: GoogleFonts.inter(color: t.textSecondary),
                            h1: GoogleFonts.inter(
                              color: t.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                            h2: GoogleFonts.inter(
                              color: t.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                            h3: GoogleFonts.inter(
                              color: t.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            listBullet: GoogleFonts.inter(color: t.textPrimary),
                          ),
                          builders: {
                            'code': CodeElementBuilder(),
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildActionBtn(Icons.copy_rounded, 'Nusxalash', () {
                      Clipboard.setData(ClipboardData(text: message.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Nusxalandi', style: GoogleFonts.inter(fontSize: 12)),
                            backgroundColor: t.surface2,
                            behavior: SnackBarBehavior.floating,
                            width: 120,
                            duration: const Duration(seconds: 1),
                          )
                      );
                    }, t),
                    if (!isUser && isLast) ...[
                      const SizedBox(width: 8),
                      _buildActionBtn(Icons.refresh_rounded, 'Qayta yaratish', () {
                        ref.read(chatProvider.notifier).regenerateLast();
                      }, t),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 12),
            _buildUserAvatar(user, t),
          ],
        ],
      ),
    );
  }

  Widget _buildActionBtn(IconData icon, String tooltip, VoidCallback onTap, AppThemeColors t) {
    return Tooltip(
      message: tooltip,
      textStyle: GoogleFonts.inter(fontSize: 11, color: Colors.white),
      decoration: BoxDecoration(color: const Color(0xFF333333), borderRadius: BorderRadius.circular(4)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: Icon(icon, size: 14, color: t.textTertiary),
        ),
      ),
    );
  }

  void _showMediaPreview(BuildContext context, ChatAttachment a, AppThemeColors t) {
    if (a.category == 'image' && a.bytes != null) {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              InteractiveViewer(
                child: Image.memory(a.bytes!),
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
    } else if (a.url != null) {
      // Kelajakda linklarni ochish funksiyasini yozish mumkin
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Link: ${a.url}', style: GoogleFonts.inter(fontSize: 12)), backgroundColor: t.surface2),
      );
    } else {
      // Agar eski chatdan (history) ochilgan bo'lsa va bytelar xotiradan tozalangan bo'lsa
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bu fayl oldingi sessiyadan qolgan, uni qayta ko\'rish uchun yuklash kerak.', style: GoogleFonts.inter(fontSize: 12)),
          backgroundColor: t.surface2,
        ),
      );
    }
  }

  Widget _buildAttachmentChip(BuildContext context, ChatAttachment a, AppThemeColors t) {
    IconData iconData = Icons.insert_drive_file;
    Color iconColor = t.primary;

    if (a.category == 'image') {
      iconData = Icons.image;
      iconColor = const Color(0xFF34A853);
    } else if (a.category == 'video') {
      iconData = Icons.video_file;
      iconColor = const Color(0xFFFF6D00);
    } else if (a.category == 'pdf') {
      iconData = Icons.picture_as_pdf;
      iconColor = const Color(0xFFEA4335);
    } else if (a.category == 'link') {
      iconData = (a.url != null && (a.url!.contains('youtube.com') || a.url!.contains('youtu.be'))) ? Icons.play_circle_fill : Icons.link;
      iconColor = const Color(0xFFEA4335);
    }

    return GestureDetector(
      onTap: () => _showMediaPreview(context, a, t),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: t.surface2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: t.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (a.category == 'image' && a.bytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.memory(a.bytes!, width: 20, height: 20, fit: BoxFit.cover),
              )
            else
              Icon(iconData, size: 16, color: iconColor),
            const SizedBox(width: 6),
            Text(
              a.name.length > 20 ? '${a.name.substring(0, 18)}...' : a.name,
              style: GoogleFonts.inter(fontSize: 11, color: t.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiAvatar(AppThemeColors t) {
    final avatar = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: t.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
    );

    if (t.hasShimmer || t.hasGlitter) {
      return _GlowAvatarWrapper(color: t.primary, child: avatar);
    }
    return avatar;
  }

  Widget _buildUserAvatar(user, AppThemeColors t) {
    final photoUrl = user?.photoURL;
    final email = user?.email ?? '';
    final initial = (user?.displayName ?? email).isNotEmpty
        ? (user?.displayName ?? email).substring(0, 1).toUpperCase()
        : 'U';

    if (photoUrl != null) {
      return CircleAvatar(
        radius: 16,
        backgroundImage: NetworkImage(photoUrl),
      );
    }

    return CircleAvatar(
      radius: 16,
      backgroundColor: t.primary.withValues(alpha: 0.7),
      child: Text(
        initial,
        style: GoogleFonts.inter(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _GlowAvatarWrapper extends StatefulWidget {
  final Widget child;
  final Color color;

  const _GlowAvatarWrapper({required this.child, required this.color});

  @override
  State<_GlowAvatarWrapper> createState() => _GlowAvatarWrapperState();
}

class _GlowAvatarWrapperState extends State<_GlowAvatarWrapper>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.15, end: 0.6).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, child) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: _anim.value),
              blurRadius: 14,
              spreadRadius: 2,
            ),
          ],
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}