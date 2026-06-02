import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/virtual_file.dart';
import '../../models/chat_session.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/chat_history_provider.dart';
import '../../providers/file_explorer_provider.dart';
import '../../providers/usage_provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/zip_downloader.dart';

class SidebarLeft extends ConsumerStatefulWidget {
  const SidebarLeft({super.key});

  @override
  ConsumerState<SidebarLeft> createState() => _SidebarLeftState();
}

class _SidebarLeftState extends ConsumerState<SidebarLeft> {
  final _promoCtrl = TextEditingController();
  bool _promoLoading = false;
  String? _promoResult;
  bool _promoExpanded = false;
  final Set<String> _expandedFolders = {};

  @override
  void dispose() {
    _promoCtrl.dispose();
    super.dispose();
  }

  Future<void> _activatePromo() async {
    final code = _promoCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _promoLoading = true;
      _promoResult = null;
    });
    final ok = await ref.read(usageProvider.notifier).activatePromo(code);
    if (mounted) {
      setState(() {
        _promoLoading = false;
        _promoResult = ok ? '✓ Faollashtirildi' : '✗ Noto\'g\'ri kod';
      });
      if (ok) _promoCtrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final files = ref.watch(fileExplorerProvider);
    final history = ref.watch(chatHistoryProvider);
    final activeSessionId = ref.watch(activeSessionIdProvider);
    final usage = ref.watch(usageProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final t = ref.watch(currentThemeProvider);

    final currentSession = history.where((s) => s.id == activeSessionId).firstOrNull;
    final projectName = currentSession?.title ?? 'arzu_project';

    return Container(
      color: t.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAppHeader(t),
          _buildUserTile(user, usage, t),
          const SizedBox(height: 4),
          _buildNewChatButton(t),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _buildHistorySection(history, activeSessionId, t),
                const SizedBox(height: 8),
                _buildPromoSection(usage, t),
                const SizedBox(height: 8),
                _buildCodeExplorerSection(files, projectName, t),
              ],
            ),
          ),
          _buildThemeSelector(t),
          _buildSignOutButton(t),
        ],
      ),
    );
  }

  Widget _buildAppHeader(AppThemeColors t) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 12, top: 16, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: t.gradient),
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
          ),
          const SizedBox(width: 10),
          RichText(
            text: TextSpan(
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: t.textPrimary,
              ),
              children: [
                const TextSpan(text: 'ARZU'),
                TextSpan(
                  text: ' Studio',
                  style: TextStyle(
                      fontWeight: FontWeight.w300, color: t.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserTile(user, UsageState usage, AppThemeColors t) {
    final displayName =
        user?.displayName ?? user?.email?.split('@').first ?? 'User';
    final email = user?.email ?? '';
    final photoUrl = user?.photoURL;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: t.primary,
            backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
            child: photoUrl == null
                ? Text(
              displayName.substring(0, 1).toUpperCase(),
              style: GoogleFonts.inter(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14),
            )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: t.textPrimary,
                  ),
                ),
                if (email.isNotEmpty)
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        fontSize: 10, color: t.textTertiary),
                  ),
              ],
            ),
          ),
          if (usage.isPremium) _buildPremiumBadge(t),
        ],
      ),
    );
  }

  Widget _buildPremiumBadge(AppThemeColors t) {
    final isDark = t.id == 'dark';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? t.surface2 : null,
        gradient: isDark
            ? null
            : const LinearGradient(
          colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: isDark ? Border.all(color: t.border) : null,
      ),
      child: Text(
        'Premium',
        style: GoogleFonts.inter(
          fontSize: 9,
          fontWeight: isDark ? FontWeight.w500 : FontWeight.bold,
          color: isDark ? t.textSecondary : const Color(0xFF1A1000),
        ),
      ),
    );
  }

  Widget _buildNewChatButton(AppThemeColors t) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        width: double.infinity,
        height: 40,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: t.userBubble,
            foregroundColor: t.primaryLight,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: () {
            ref.read(chatProvider.notifier).clearChat();
            if (Scaffold.of(context).isDrawerOpen) {
              Navigator.pop(context);
            }
          },
          icon: const Icon(Icons.add, size: 18),
          label: Text(
            'New Chat',
            style:
            GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }

  Widget _buildHistorySection(
      List history, String? activeSessionId, AppThemeColors t) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        leading: Icon(Icons.history_rounded, size: 18, color: t.textSecondary),
        title: Text(
          'History',
          style: GoogleFonts.inter(
              fontSize: 13,
              color: t.textPrimary,
              fontWeight: FontWeight.w500),
        ),
        iconColor: t.textTertiary,
        collapsedIconColor: t.textTertiary,
        children: history.isEmpty
            ? [
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'No chats yet',
              style:
              GoogleFonts.inter(color: t.textTertiary, fontSize: 12),
            ),
          )
        ]
            : history
            .map<Widget>(
                (session) => _buildSessionTile(session, activeSessionId, t))
            .toList(),
      ),
    );
  }

  Widget _buildSessionTile(session, String? activeSessionId, AppThemeColors t) {
    final isActive = activeSessionId == session.id;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: isActive ? t.userBubble : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        dense: true,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        title: Text(
          session.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: isActive ? t.primaryLight : t.textSecondary,
          ),
        ),
        trailing: IconButton(
          icon: Icon(Icons.delete_outline, size: 14, color: t.textTertiary),
          onPressed: () => ref
              .read(chatHistoryProvider.notifier)
              .deleteSession(session.id),
          style: IconButton.styleFrom(
              minimumSize: const Size(28, 28), padding: EdgeInsets.zero),
        ),
        onTap: () {
          ref.read(chatHistoryProvider.notifier).switchSession(session.id);
          if (Scaffold.of(context).isDrawerOpen) {
            Navigator.pop(context);
          }
        },
      ),
    );
  }

  Widget _buildPromoSection(UsageState usage, AppThemeColors t) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: _promoExpanded || !usage.isPremium,
        onExpansionChanged: (v) => setState(() => _promoExpanded = v),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
        leading: Icon(
          Icons.workspace_premium_rounded,
          size: 18,
          color: usage.isPremium && t.id != 'dark' ? const Color(0xFFFFD700) : t.textSecondary,
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Text(
                'Premium Access',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                    fontSize: 13,
                    color: t.textPrimary,
                    fontWeight: FontWeight.w500),
              ),
            ),
            if (usage.isPremium) ...[
              const SizedBox(width: 4),
              _buildPremiumBadge(t),
            ],
          ],
        ),
        iconColor: t.textTertiary,
        collapsedIconColor: t.textTertiary,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (usage.isPremium)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: t.id == 'dark' ? t.surface2 : const Color(0xFFFFD700).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: t.id == 'dark' ? t.border : const Color(0xFFFFD700).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 14, color: t.id == 'dark' ? t.textSecondary : const Color(0xFFFFD700)),
                        const SizedBox(width: 8),
                        Text(
                          'Premium faollashtirilgan',
                          style: GoogleFonts.inter(
                              fontSize: 11,
                              color: t.id == 'dark' ? t.textSecondary : const Color(0xFFFFD700)),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoCtrl,
                        obscureText: true,
                        style: GoogleFonts.inter(
                            color: t.textPrimary, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Enter promo code',
                          hintStyle: GoogleFonts.inter(
                              color: t.textTertiary, fontSize: 12),
                          filled: true,
                          fillColor: t.surface2,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: t.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: t.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: t.primary),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _activatePromo(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 38,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: t.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                          padding:
                          const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: _promoLoading ? null : _activatePromo,
                        child: _promoLoading
                            ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 1.5),
                        )
                            : Text('Apply',
                            style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
                if (_promoResult != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _promoResult!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: _promoResult!.startsWith('✓')
                            ? const Color(0xFF34A853)
                            : const Color(0xFFEA4335),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                _buildUsageBar(usage, t),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsageBar(UsageState usage, AppThemeColors t) {
    if (!usage.initialized) return const SizedBox.shrink();

    final fraction =
    (usage.usedToday / usage.dailyLimit).clamp(0.0, 1.0);
    final isHigh = fraction >= 0.8;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              usage.isUnlimited
                  ? 'Unlimited messages'
                  : '${usage.usedToday}/${usage.dailyLimit} bugun',
              style: GoogleFonts.inter(
                  fontSize: 11, color: t.textSecondary),
            ),
            Text(
              usage.isUnlimited ? '∞' : '${usage.remaining} qoldi',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: isHigh ? const Color(0xFFFF8C00) : t.textSecondary,
              ),
            ),
          ],
        ),
        if (!usage.isUnlimited) ...[
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              backgroundColor: t.border,
              valueColor: AlwaysStoppedAnimation(
                isHigh ? const Color(0xFFFF8C00) : t.primary,
              ),
              minHeight: 4,
            ),
          ),
        ],
      ],
    );
  }

  Map<String, dynamic> _buildFileTree(List<VirtualFile> files) {
    final tree = <String, dynamic>{};
    for (final file in files) {
      final parts = file.path.replaceAll('\\', '/').split('/');
      var current = tree;
      for (int i = 0; i < parts.length - 1; i++) {
        current.putIfAbsent(parts[i], () => <String, dynamic>{});
        current = current[parts[i]] as Map<String, dynamic>;
      }
      current[parts.last] = file;
    }
    return tree;
  }

  Widget _buildCodeExplorerSection(List<VirtualFile> files, String projectName, AppThemeColors t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Icon(Icons.folder_open_rounded, size: 16, color: t.textSecondary),
              const SizedBox(width: 8),
              Text(
                'Code Explorer',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: t.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (files.isNotEmpty)
                GestureDetector(
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final path = await ZipDownloader.createZip(files, projectName);
                    messenger.showSnackBar(SnackBar(
                      content: Text(path.startsWith('Downloaded')
                          ? '✓ $path'
                          : 'Saved: $path'),
                      backgroundColor: t.surface2,
                    ));
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: t.userBubble,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.download, size: 12, color: t.primaryLight),
                        const SizedBox(width: 4),
                        Text('.zip', style: GoogleFonts.inter(fontSize: 10, color: t.primaryLight)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (files.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('No extracted files yet',
                style: GoogleFonts.inter(color: t.textTertiary, fontSize: 12)),
          )
        else
          ..._buildTreeNodes(_buildFileTree(files), '', 0, t),
      ],
    );
  }

  List<Widget> _buildTreeNodes(
      Map<String, dynamic> nodes,
      String pathPrefix,
      int depth,
      AppThemeColors t,
      ) {
    final widgets = <Widget>[];
    final sorted = nodes.entries.toList()
      ..sort((a, b) {
        final aIsFolder = a.value is Map;
        final bIsFolder = b.value is Map;
        if (aIsFolder && !bIsFolder) return -1;
        if (!aIsFolder && bIsFolder) return 1;
        return a.key.compareTo(b.key);
      });

    for (final entry in sorted) {
      final name = entry.key;
      final value = entry.value;
      final fullPath = pathPrefix.isEmpty ? name : '$pathPrefix/$name';

      if (value is VirtualFile) {
        widgets.add(InkWell(
          onTap: () => _showFileDialog(value, t),
          child: Padding(
            padding: EdgeInsets.only(
              left: 14.0 + depth * 14.0,
              right: 8,
              top: 3,
              bottom: 3,
            ),
            child: Row(children: [
              Icon(Icons.insert_drive_file_outlined, size: 13, color: t.textTertiary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 11, color: t.textPrimary)),
              ),
            ]),
          ),
        ));
      } else {
        final isExpanded = _expandedFolders.contains(fullPath);
        widgets.add(InkWell(
          onTap: () => setState(() => isExpanded
              ? _expandedFolders.remove(fullPath)
              : _expandedFolders.add(fullPath)),
          child: Padding(
            padding: EdgeInsets.only(
              left: 14.0 + depth * 14.0,
              right: 8,
              top: 3,
              bottom: 3,
            ),
            child: Row(children: [
              Icon(
                isExpanded ? Icons.folder_open_rounded : Icons.folder_rounded,
                size: 13,
                color: t.primary.withValues(alpha: 0.8),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(name,
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        color: t.textSecondary,
                        fontWeight: FontWeight.w500)),
              ),
              Icon(
                isExpanded ? Icons.expand_less : Icons.expand_more,
                size: 12,
                color: t.textTertiary,
              ),
            ]),
          ),
        ));
        if (isExpanded) {
          widgets.addAll(
            _buildTreeNodes(value as Map<String, dynamic>, fullPath, depth + 1, t),
          );
        }
      }
    }
    return widgets;
  }

  void _showFileDialog(VirtualFile f, AppThemeColors t) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: t.surface,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.all(16),
        child: Container(
          width: 800,
          height: MediaQuery.of(context).size.height * 0.8,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.insert_drive_file_outlined,
                      color: t.primaryLight, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      f.path,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: t.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: t.textSecondary, size: 18),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              Divider(color: t.border, height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    f.content,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      color: t.textPrimary,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSelector(AppThemeColors t) {
    final currentMode = ref.watch(themeProvider);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          Icon(Icons.palette_outlined, size: 14, color: t.textTertiary),
          const SizedBox(width: 8),
          Text(
            'Theme',
            style:
            GoogleFonts.inter(fontSize: 12, color: t.textTertiary),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: AppThemes.all.map((theme) {
                  final mode = AppThemes.modeFromId(theme.id);
                  final isSelected = currentMode == mode;
                  return GestureDetector(
                    onTap: () =>
                        ref.read(themeProvider.notifier).setTheme(mode),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 22,
                      height: 22,
                      margin: const EdgeInsets.only(left: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: theme.gradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.transparent,
                          width: isSelected ? 2 : 0,
                        ),
                        boxShadow: isSelected
                            ? [
                          BoxShadow(
                            color: theme.primary.withValues(alpha: 0.6),
                            blurRadius: 8,
                            spreadRadius: 1,
                          )
                        ]
                            : [],
                      ),
                      child: isSelected
                          ? const Icon(Icons.check, size: 10, color: Colors.white)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignOutButton(AppThemeColors t) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        height: 40,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: t.textSecondary,
            side: BorderSide(color: t.border),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () async {
            await ref.read(authServiceProvider).signOut();
          },
          icon: const Icon(Icons.logout, size: 16),
          label: Text(
            'Sign Out',
            style: GoogleFonts.inter(fontSize: 13),
          ),
        ),
      ),
    );
  }
}