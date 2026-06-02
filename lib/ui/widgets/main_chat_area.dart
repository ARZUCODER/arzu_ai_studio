import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/ui_provider.dart';
import '../../providers/usage_provider.dart';
import '../../providers/theme_provider.dart';
import 'message_bubble.dart';
import 'chat_input_field.dart';

class MainChatArea extends ConsumerStatefulWidget {
  final bool isMobile;
  const MainChatArea({super.key, required this.isMobile});

  @override
  ConsumerState<MainChatArea> createState() => _MainChatAreaState();
}

class _MainChatAreaState extends ConsumerState<MainChatArea> {
  final ScrollController _scrollCtrl = ScrollController();
  bool _showScrollBtn = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    final atBottom = _isAtBottom;
    if (!atBottom != _showScrollBtn) {
      setState(() => _showScrollBtn = !atBottom);
    }
  }

  bool get _isAtBottom {
    if (!_scrollCtrl.hasClients) return true;
    final max = _scrollCtrl.position.maxScrollExtent;
    if (max <= 0) return true;
    return max - _scrollCtrl.offset < 140;
  }

  void _scrollToBottom() {
    if (!_scrollCtrl.hasClients) return;
    _scrollCtrl.animateTo(
      _scrollCtrl.position.maxScrollExtent,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatProvider);
    final isLoading = ref.watch(isLoadingProvider);
    final isTyping = ref.watch(isTypingProvider);
    final timer = ref.watch(generationTimerProvider);
    final promptTokens = ref.watch(promptTokenCountProvider);
    final isLeftOpen = ref.watch(leftSidebarProvider);
    final isRightOpen = ref.watch(rightSidebarProvider);
    final usage = ref.watch(usageProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final t = ref.watch(currentThemeProvider);

    ref.listen<List<Message>>(chatProvider, (prev, next) {
      if (next.isEmpty) return;
      final prevLen = prev?.length ?? 0;
      if (next.length <= prevLen && !isTyping) return;

      final isUserMsg = next.last.role == MessageRole.user;
      if (isUserMsg || _isAtBottom || isTyping) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToBottom();
        });
      }
    });

    return Column(
      children: [
        _buildHeader(context, t, isLoading, timer, promptTokens, isLeftOpen, isRightOpen, usage, user),
        Expanded(
          child: Stack(
            children: [
              GestureDetector(
                onTap: widget.isMobile
                    ? () => FocusScope.of(context).unfocus()
                    : null,
                behavior: HitTestBehavior.translucent,
                child: messages.isEmpty
                    ? _buildEmptyState(context, t)
                    : ListView.builder(
                  controller: _scrollCtrl,
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isMobile ? 12.0 : 32.0,
                    vertical: 16.0,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (_, i) => MessageBubble(
                    message: messages[i],
                    isLast: i == messages.length - 1,
                  ),
                ),
              ),
              if (messages.isNotEmpty)
                Positioned(
                  bottom: 14,
                  right: widget.isMobile ? 14 : 22,
                  child: AnimatedScale(
                    scale: _showScrollBtn ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    child: AnimatedOpacity(
                      opacity: _showScrollBtn ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: FloatingActionButton.small(
                        heroTag: 'scroll_to_bottom',
                        onPressed: _scrollToBottom,
                        backgroundColor: t.surface2,
                        elevation: 6,
                        shape: const CircleBorder(),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: t.primaryLight,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              if (isTyping)
                Positioned(
                  bottom: _showScrollBtn ? 68 : 14,
                  right: widget.isMobile ? 14 : 22,
                  child: FloatingActionButton.small(
                    heroTag: 'skip_typing',
                    onPressed: () => ref.read(chatProvider.notifier).skipTyping(),
                    backgroundColor: t.surface2,
                    child: Icon(Icons.arrow_downward_rounded, color: t.primaryLight, size: 20),
                  ),
                ),
            ],
          ),
        ),
        if (isLoading) _GlitterBar(colors: t.gradient),
        ChatInputField(isMobile: widget.isMobile),
      ],
    );
  }

  Widget _buildHeader(
      BuildContext context,
      AppThemeColors t,
      bool isLoading,
      double timer,
      int promptTokens,
      bool isLeftOpen,
      bool isRightOpen,
      UsageState usage,
      dynamic user,
      ) {
    final isMobile = widget.isMobile;
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: t.bg,
        border: Border(bottom: BorderSide(color: t.border, width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              isMobile
                  ? Icons.menu
                  : (isLeftOpen ? Icons.menu_open : Icons.menu),
              color: t.textSecondary,
              size: 22,
            ),
            onPressed: () {
              if (isMobile) {
                Scaffold.of(context).openDrawer();
              } else {
                ref.read(leftSidebarProvider.notifier).state = !isLeftOpen;
              }
            },
          ),
          const SizedBox(width: 4),
          ShaderMask(
            shaderCallback: (bounds) =>
                LinearGradient(colors: t.gradient).createShader(bounds),
            child: Text(
              'Playground',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Tokenlar endi doimiy ko'rinib turadi
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: t.surface2,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: t.border),
            ),
            child: Row(
              children: [
                Icon(Icons.data_usage_rounded, size: 12, color: t.primaryLight),
                const SizedBox(width: 4),
                Text(
                  '$promptTokens tokens',
                  style: GoogleFonts.inter(fontSize: 11, color: t.textPrimary, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (isLoading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: t.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PulsingDot(color: t.primary),
                  const SizedBox(width: 6),
                  Text(
                    '${timer.toStringAsFixed(1)}s',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: t.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(width: 8),
          if (isMobile || !isRightOpen)
            IconButton(
              style: IconButton.styleFrom(
                backgroundColor: t.surface,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                if (isMobile) {
                  Scaffold.of(context).openEndDrawer();
                } else {
                  ref.read(rightSidebarProvider.notifier).state = true;
                }
              },
              icon: Icon(Icons.tune, size: 18, color: t.primaryLight),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppThemeColors t) {
    final isMobile = widget.isMobile;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 20 : 48,
          vertical: 32,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShaderMask(
              shaderCallback: (bounds) =>
                  LinearGradient(colors: t.gradient).createShader(bounds),
              child: Text(
                'Explore ARZU models',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: isMobile ? 26 : 32,
                  fontWeight: FontWeight.w300,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Ask anything, build anything',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: t.textTertiary,
              ),
            ),
            const SizedBox(height: 40),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: [
                _buildCard(
                  Icons.star_border_rounded,
                  'Featured',
                  'Test our most advanced and newest models.',
                  true,
                  t,
                ),
                _buildCard(
                  Icons.code_rounded,
                  'Code & Chat',
                  'Build chatbots, agents, and code with ARZU.',
                  false,
                  t,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(
      IconData icon,
      String title,
      String subtitle,
      bool accent,
      AppThemeColors t,
      ) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.border),
        boxShadow: [
          BoxShadow(
            color: t.primary.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: accent
                  ? LinearGradient(colors: [
                t.primary.withValues(alpha: 0.25),
                t.primaryLight.withValues(alpha: 0.15),
              ])
                  : null,
              color: accent ? null : t.userBubble,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: t.primaryLight, size: 20),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: t.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: t.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}

class _GlitterBar extends StatefulWidget {
  final List<Color> colors;
  const _GlitterBar({required this.colors});

  @override
  State<_GlitterBar> createState() => _GlitterBarState();
}

class _GlitterBarState extends State<_GlitterBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final barColors = widget.colors.length >= 2
        ? [...widget.colors, widget.colors.first]
        : [widget.colors.first, widget.colors.first];

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        height: 2,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            stops: List.generate(
              barColors.length,
                  (i) => i / (barColors.length - 1),
            ),
            colors: barColors,
            transform: GradientRotation(_ctrl.value * 2 * 3.14159),
          ),
        ),
      ),
    );
  }
}