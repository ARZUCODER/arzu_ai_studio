import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/ui_provider.dart';
import '../../providers/theme_provider.dart';
import '../widgets/sidebar_left.dart';
import '../widgets/main_chat_area.dart';
import '../widgets/sidebar_right.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey _mainChatKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final isLeftOpen = ref.watch(leftSidebarProvider);
    final isRightOpen = ref.watch(rightSidebarProvider);
    final isMobile = MediaQuery.of(context).size.width < 900;
    final t = ref.watch(currentThemeProvider);

    if (isMobile) {
      return Scaffold(
        backgroundColor: t.bg,
        resizeToAvoidBottomInset: true,
        drawer: Drawer(
          backgroundColor: t.bg,
          width: 280,
          child: const SidebarLeft(),
        ),
        endDrawer: Drawer(
          backgroundColor: t.bg,
          width: 300,
          child: const SidebarRight(),
        ),
        body: ColoredBox(
          color: t.bg,
          child: SafeArea(
            bottom: false,
            child: MainChatArea(key: _mainChatKey, isMobile: isMobile),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: t.bg,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            width: isLeftOpen ? 260 : 0,
            child: ClipRect(
              child: isLeftOpen ? const SidebarLeft() : const SizedBox(),
            ),
          ),
          if (isLeftOpen)
            VerticalDivider(width: 1, thickness: 1, color: t.border),
          Expanded(
            child: MainChatArea(key: _mainChatKey, isMobile: false),
          ),
          if (isRightOpen)
            VerticalDivider(width: 1, thickness: 1, color: t.border),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            width: isRightOpen ? 300 : 0,
            child: ClipRect(
              child: isRightOpen ? const SidebarRight() : const SizedBox(),
            ),
          ),
        ],
      ),
    );
  }
}