import 'package:flutter_riverpod/flutter_riverpod.dart';

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});

class SettingsState {
  final String selectedModel;
  final double temperature;
  final bool showExactPath;
  final bool noComments;
  final String thinkingLevel;
  final bool expandAllCodeBlocks;
  final String systemInstruction;
  final bool developerMode;

  SettingsState({
    this.selectedModel = 'gemini-2.5-pro', // To'g'rilandi
    this.temperature = 1.0,
    this.showExactPath = true,
    this.noComments = true,
    this.thinkingLevel = 'High',
    this.expandAllCodeBlocks = true,
    this.systemInstruction = '',
    this.developerMode = false,
  });

  SettingsState copyWith({
    String? selectedModel,
    double? temperature,
    bool? showExactPath,
    bool? noComments,
    String? thinkingLevel,
    bool? expandAllCodeBlocks,
    String? systemInstruction,
    bool? developerMode,
  }) {
    return SettingsState(
      selectedModel: selectedModel ?? this.selectedModel,
      temperature: temperature ?? this.temperature,
      showExactPath: showExactPath ?? this.showExactPath,
      noComments: noComments ?? this.noComments,
      thinkingLevel: thinkingLevel ?? this.thinkingLevel,
      expandAllCodeBlocks: expandAllCodeBlocks ?? this.expandAllCodeBlocks,
      systemInstruction: systemInstruction ?? this.systemInstruction,
      developerMode: developerMode ?? this.developerMode,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(SettingsState());

  void updateModel(String model) => state = state.copyWith(selectedModel: model);
  void updateTemperature(double temp) => state = state.copyWith(temperature: temp);
  void toggleExactPath(bool value) => state = state.copyWith(showExactPath: value);
  void toggleNoComments(bool value) => state = state.copyWith(noComments: value);
  void updateThinkingLevel(String level) => state = state.copyWith(thinkingLevel: level);
  void toggleExpandAllCode(bool value) => state = state.copyWith(expandAllCodeBlocks: value);
  void updateSystemInstruction(String instruction) => state = state.copyWith(systemInstruction: instruction);
  void toggleDeveloperMode(bool value) => state = state.copyWith(developerMode: value);
}