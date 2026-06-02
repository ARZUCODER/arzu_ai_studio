import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/settings_provider.dart';
import '../../providers/ui_provider.dart';
import '../../providers/theme_provider.dart';

class SidebarRight extends ConsumerStatefulWidget {
  const SidebarRight({super.key});

  @override
  ConsumerState<SidebarRight> createState() => _SidebarRightState();
}

class _SidebarRightState extends ConsumerState<SidebarRight> {
  late TextEditingController _systemInstructionController;

  @override
  void initState() {
    super.initState();
    _systemInstructionController = TextEditingController(
      text: ref.read(settingsProvider).systemInstruction,
    );
  }

  @override
  void dispose() {
    _systemInstructionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final t = ref.watch(currentThemeProvider);

    ref.listen<SettingsState>(settingsProvider, (previous, next) {
      if (next.systemInstruction != _systemInstructionController.text) {
        _systemInstructionController.text = next.systemInstruction;
      }
    });

    return Container(
      color: t.surface,
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Run settings',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: t.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, size: 18, color: t.textSecondary),
                onPressed: () =>
                ref.read(rightSidebarProvider.notifier).state = false,
              ),
            ],
          ),
          const SizedBox(height: 16),

          _buildCard(
            t: t,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                dropdownColor: t.surface2,
                icon: Icon(Icons.keyboard_arrow_down, color: t.textSecondary),
                value: settings.selectedModel,
                style: GoogleFonts.inter(
                    fontSize: 15,
                    color: t.textPrimary,
                    fontWeight: FontWeight.w500),
                items: [
                  DropdownMenuItem(
                    value: 'gemini-2.5-flash',
                    child: Text('Gemini 2.5 Flash',
                        style: GoogleFonts.inter(color: t.textPrimary)),
                  ),
                  DropdownMenuItem(
                    value: 'gemini-2.5-pro',
                    child: Text('Gemini 2.5 Pro',
                        style: GoogleFonts.inter(color: t.textPrimary)),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) settingsNotifier.updateModel(val);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),

          _buildCard(
            t: t,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Developer Mode',
                      style: GoogleFonts.inter(
                          fontSize: 14,
                          color: t.textPrimary,
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Coding helper options',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: t.textTertiary),
                    ),
                  ],
                ),
                Switch(
                  value: settings.developerMode,
                  onChanged: settingsNotifier.toggleDeveloperMode,
                  activeThumbColor: t.bg,
                  activeTrackColor: t.primaryLight,
                  inactiveThumbColor: t.textSecondary,
                  inactiveTrackColor: t.surface2,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState: settings.developerMode
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            secondChild: const SizedBox.shrink(),
            firstChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCard(
                  t: t,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Arzu Tools',
                        style: GoogleFonts.inter(
                            fontSize: 14,
                            color: t.textPrimary,
                            fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 12),
                      _buildToggle('Expand all codes',
                          settings.expandAllCodeBlocks,
                          settingsNotifier.toggleExpandAllCode, t),
                      _buildToggle('Show exact paths', settings.showExactPath,
                          settingsNotifier.toggleExactPath, t),
                      _buildToggle('No comments', settings.noComments,
                          settingsNotifier.toggleNoComments, t),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),

          Text(
            'System instructions',
            style: GoogleFonts.inter(fontSize: 13, color: t.textSecondary),
          ),
          const SizedBox(height: 8),
          _buildCard(
            t: t,
            child: TextField(
              controller: _systemInstructionController,
              maxLines: 4,
              minLines: 2,
              style: GoogleFonts.inter(color: t.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText:
                'Optional tone and style instructions for the model',
                hintStyle: GoogleFonts.inter(color: t.textTertiary),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: settingsNotifier.updateSystemInstruction,
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Thinking level',
            style: GoogleFonts.inter(fontSize: 13, color: t.textSecondary),
          ),
          const SizedBox(height: 8),
          _buildCard(
            t: t,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                dropdownColor: t.surface2,
                icon: Icon(Icons.keyboard_arrow_down, color: t.textSecondary),
                value: settings.thinkingLevel,
                style: GoogleFonts.inter(fontSize: 14, color: t.textPrimary),
                items: [
                  DropdownMenuItem(
                    value: 'Low',
                    child: Text('Low (Fast)',
                        style: GoogleFonts.inter(color: t.textPrimary)),
                  ),
                  DropdownMenuItem(
                    value: 'Medium',
                    child: Text('Medium',
                        style: GoogleFonts.inter(color: t.textPrimary)),
                  ),
                  DropdownMenuItem(
                    value: 'High',
                    child: Text('High (Deep reasoning)',
                        style: GoogleFonts.inter(color: t.textPrimary)),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) settingsNotifier.updateThinkingLevel(val);
                },
              ),
            ),
          ),
          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Temperature',
                  style: GoogleFonts.inter(
                      fontSize: 13, color: t.textSecondary)),
              Text(
                settings.temperature.toStringAsFixed(1),
                style: GoogleFonts.inter(fontSize: 13, color: t.textPrimary),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2.0,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
              activeTrackColor: t.primaryLight,
              inactiveTrackColor: t.surface2,
              thumbColor: t.primaryLight,
            ),
            child: Slider(
              value: settings.temperature,
              min: 0.0,
              max: 2.0,
              onChanged: settingsNotifier.updateTemperature,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required AppThemeColors t, required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: t.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.border),
      ),
      child: child,
    );
  }

  Widget _buildToggle(
      String title, bool value, Function(bool) onChanged, AppThemeColors t) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.inter(fontSize: 13, color: t.textSecondary),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: t.bg,
            activeTrackColor: t.primaryLight,
            inactiveThumbColor: t.textSecondary,
            inactiveTrackColor: t.surface2,
          ),
        ],
      ),
    );
  }
}