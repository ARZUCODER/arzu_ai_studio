import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_vertexai/firebase_vertexai.dart';
import '../models/message.dart';
import 'settings_provider.dart';
import 'chat_history_provider.dart';
import 'usage_provider.dart';

final isLoadingProvider = StateProvider<bool>((ref) => false);
final isTypingProvider = StateProvider<bool>((ref) => false);
final generationTimerProvider = StateProvider<double>((ref) => 0.0);
final promptTokenCountProvider = StateProvider<int>((ref) => 0);

final chatProvider = StateNotifierProvider<ChatNotifier, List<Message>>((ref) {
  return ChatNotifier(ref);
});

class ChatNotifier extends StateNotifier<List<Message>> {
  final Ref ref;
  Timer? _timer;
  Timer? _typewriterTimer;
  String _fullPendingText = '';
  String _currentTypedText = '';

  ChatNotifier(this.ref) : super([]);

  void loadSession(List<Message> messages) {
    _cancelTyping();
    state = messages;
    ref.read(isLoadingProvider.notifier).state = false;
    ref.read(generationTimerProvider.notifier).state = 0.0;
    _timer?.cancel();
  }

  void clearChat() {
    _cancelTyping();
    ref.read(chatHistoryProvider.notifier).createNewSession();
  }

  void stopGeneration() {
    _cancelTyping();
    ref.read(isLoadingProvider.notifier).state = false;
    _timer?.cancel();
  }

  void _cancelTyping() {
    _typewriterTimer?.cancel();
    ref.read(isTypingProvider.notifier).state = false;
  }

  void skipTyping() {
    if (ref.read(isTypingProvider)) {
      _cancelTyping();
      if (state.isNotEmpty && state.last.role == MessageRole.ai) {
        state = [
          ...state.sublist(0, state.length - 1),
          Message(text: _fullPendingText, role: MessageRole.ai)
        ];
        ref.read(chatHistoryProvider.notifier).updateActiveSessionMessages(state);
      }
    }
  }

  void _startTypewriter(String text) {
    _fullPendingText = text;
    _currentTypedText = '';
    ref.read(isTypingProvider.notifier).state = true;

    state = [...state, Message(text: '', role: MessageRole.ai)];

    int index = 0;
    _typewriterTimer = Timer.periodic(const Duration(milliseconds: 2), (timer) {
      if (index < _fullPendingText.length) {
        int end = (index + 20).clamp(0, _fullPendingText.length);
        _currentTypedText += _fullPendingText.substring(index, end);
        index = end;
        state = [
          ...state.sublist(0, state.length - 1),
          Message(text: _currentTypedText, role: MessageRole.ai)
        ];
      } else {
        skipTyping();
      }
    });
  }

  String _buildInstruction(SettingsState settings) {
    if (settings.developerMode) {
      String inst = settings.systemInstruction.isNotEmpty
          ? '${settings.systemInstruction}\n\n'
          : "Sen ARZU AI STUDIO nomli dasturchilar uchun maxsus sun'iy intellektsan. Javoblaringni Markdown formatida ber.\n";
      if (settings.showExactPath) {
        inst += "QAT'IY QOIDA: Har qanday kod blokidan oldin albatta faylning to'liq yo'lini quyidagi formatda yoz: File: [manzil]\n";
      }
      if (settings.noComments) {
        inst += "QAT'IY QOIDA: Kod yozishda umuman izoh ishlatma. Faqat toza kod ber.\n";
      }
      if (settings.thinkingLevel == 'High') {
        inst += "Javob berishdan oldin chuqur o'ylab, qadam-ba-qadam mantiqiy tahlil qil va eng optimal kodni yoz.\n";
      } else if (settings.thinkingLevel == 'Low') {
        inst += "Iloji boricha tez va qisqa javob ber.\n";
      }
      return inst;
    }
    return settings.systemInstruction.isNotEmpty
        ? settings.systemInstruction
        : "Sen ARZU AI STUDIO nomli foydali va aqlli sun'iy intellektsan. Har qanday mavzuda erkin suhbatlash va savollarga to'g'ri, aniq javob ber.\n";
  }

  List<Content> _buildHistory() {
    final history = state
        .where((m) => m.role == MessageRole.user || m.role == MessageRole.ai)
        .map((m) => m.role == MessageRole.user
        ? Content.text(m.aiText ?? m.text)
        : Content.model([TextPart(m.text)]))
        .toList();
    if (history.isNotEmpty) history.removeLast();
    return history;
  }

  void _startTimer() {
    ref.read(generationTimerProvider.notifier).state = 0.0;
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      ref.read(generationTimerProvider.notifier).state += 0.1;
    });
  }

  bool _checkLimit() {
    final usage = ref.read(usageProvider);
    if (!usage.initialized) return false;
    if (!usage.canSend) {
      state = [
        ...state,
        Message(
          text: "⚠️ **Daily limit reached** — you've used all ${usage.dailyLimit} messages for today.\n\nEnter a **promo code** in the sidebar to unlock more, or come back tomorrow.",
          role: MessageRole.ai,
        ),
      ];
      return false;
    }
    return true;
  }

  Future<void> _generateChatTitle(String userText, String aiText) async {
    try {
      final model = FirebaseVertexAI.instance.generativeModel(
        model: 'gemini-2.5-flash',
        generationConfig: GenerationConfig(temperature: 0.3),
        systemInstruction: Content.system("You are a title generator. Based on the prompt and response, generate a 2-4 word short project name for this chat. Do not use quotes, punctuation, or explanations. Just the raw text."),
      );
      final prompt = "User: $userText\n\nAI: ${aiText.length > 500 ? aiText.substring(0, 500) : aiText}";
      final res = await model.generateContent([Content.text(prompt)]);
      final title = res.text?.trim().replaceAll(RegExp(r'["*\n]'), '');
      if (title != null && title.isNotEmpty) {
        final activeId = ref.read(activeSessionIdProvider);
        if (activeId != null) {
          ref.read(chatHistoryProvider.notifier).updateSessionTitle(activeId, title);
        }
      }
    } catch (_) {}
  }

  void _handleError(dynamic e) {
    String err = e.toString();
    if (err.contains('Failed to fetch') || err.contains('ClientException')) {
      err = "Tarmog'ingizni tekshiring yoki so'rov bloklandi. Sababi: Model nomi noto'g'ri (Gemini 2.5 Pro ni tanlang) yoki fayl hajmi juda katta.";
    }
    if (ref.read(isLoadingProvider)) {
      state = [...state, Message(text: '⚠️ **Xatolik yuz berdi:**\n$err', role: MessageRole.ai)];
      ref.read(chatHistoryProvider.notifier).updateActiveSessionMessages(state);
    }
    _timer?.cancel();
    ref.read(isLoadingProvider.notifier).state = false;
  }

  Future<void> sendMessage(String text, {List<ChatAttachment> attachments = const [], String? aiText}) async {
    if (text.trim().isEmpty && attachments.isEmpty) return;
    if (!_checkLimit()) return;
    _cancelTyping();

    final settings = ref.read(settingsProvider);
    if (ref.read(activeSessionIdProvider) == null) {
      ref.read(chatHistoryProvider.notifier).createNewSession(text.isNotEmpty ? text : 'Fayllar');
    }

    state = [...state, Message(text: text, aiText: aiText ?? text, role: MessageRole.user, attachments: attachments)];
    ref.read(chatHistoryProvider.notifier).updateActiveSessionMessages(state);
    ref.read(isLoadingProvider.notifier).state = true;
    ref.read(promptTokenCountProvider.notifier).state = 0;
    await ref.read(usageProvider.notifier).recordUsage();
    _startTimer();

    try {
      final model = FirebaseVertexAI.instance.generativeModel(
        model: settings.selectedModel,
        generationConfig: GenerationConfig(temperature: settings.temperature),
        systemInstruction: Content.system(_buildInstruction(settings)),
      );
      final chatSession = model.startChat(history: _buildHistory());
      final response = await chatSession.sendMessage(Content.text(aiText ?? (text.isEmpty ? "Fayllarni tahlil qil" : text)));

      if (ref.read(isLoadingProvider) && response.text != null) {
        _timer?.cancel();
        ref.read(isLoadingProvider.notifier).state = false;
        _startTypewriter(response.text!);

        if (state.length == 2) {
          _generateChatTitle(text, response.text!);
        }
      }
    } catch (e) {
      _handleError(e);
    }
  }

  Future<void> sendMessageRich({
    required String displayText,
    required String aiText,
    required List<ChatAttachment> attachments,
    List<({String mimeType, Uint8List bytes})> binaryFiles = const [],
  }) async {
    if (aiText.trim().isEmpty && binaryFiles.isEmpty) return;
    if (!_checkLimit()) return;
    _cancelTyping();

    final settings = ref.read(settingsProvider);
    if (ref.read(activeSessionIdProvider) == null) {
      ref.read(chatHistoryProvider.notifier).createNewSession(displayText.isNotEmpty ? displayText : 'Fayllar');
    }

    state = [...state, Message(text: displayText, aiText: aiText, role: MessageRole.user, attachments: attachments)];
    ref.read(chatHistoryProvider.notifier).updateActiveSessionMessages(state);
    ref.read(isLoadingProvider.notifier).state = true;
    ref.read(promptTokenCountProvider.notifier).state = 0;
    await ref.read(usageProvider.notifier).recordUsage();
    _startTimer();

    try {
      final model = FirebaseVertexAI.instance.generativeModel(
        model: settings.selectedModel,
        generationConfig: GenerationConfig(temperature: settings.temperature),
        systemInstruction: Content.system(_buildInstruction(settings)),
      );
      final chatSession = model.startChat(history: _buildHistory());

      final parts = <Part>[TextPart(aiText)];
      for (final f in binaryFiles) {
        parts.add(DataPart(f.mimeType, f.bytes));
      }

      final response = await chatSession.sendMessage(Content.multi(parts));

      if (ref.read(isLoadingProvider) && response.text != null) {
        _timer?.cancel();
        ref.read(isLoadingProvider.notifier).state = false;
        _startTypewriter(response.text!);

        if (state.length == 2) {
          _generateChatTitle(displayText, response.text!);
        }
      }
    } catch (e) {
      _handleError(e);
    }
  }

  void regenerateLast() {
    if (state.isEmpty) return;
    final lastUserIdx = state.lastIndexWhere((m) => m.role == MessageRole.user);
    if (lastUserIdx == -1) return;

    final userMsg = state[lastUserIdx];
    state = state.sublist(0, lastUserIdx);

    if (userMsg.attachments.isEmpty) {
      sendMessage(userMsg.text, aiText: userMsg.aiText);
    } else {
      final binaries = userMsg.attachments
          .where((a) => a.bytes != null)
          .map((a) => (
      mimeType: _getMimeType(a.name),
      bytes: a.bytes!
      )).toList();

      if (binaries.isEmpty) {
        sendMessage(userMsg.text, aiText: userMsg.aiText, attachments: userMsg.attachments);
      } else {
        sendMessageRich(
          displayText: userMsg.text,
          aiText: userMsg.aiText ?? userMsg.text,
          attachments: userMsg.attachments,
          binaryFiles: binaries,
        );
      }
    }
  }

  String _getMimeType(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    const map = {
      'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png',
      'gif': 'image/gif', 'webp': 'image/webp', 'bmp': 'image/bmp',
      'pdf': 'application/pdf',
      'mp3': 'audio/mpeg', 'wav': 'audio/wav', 'm4a': 'audio/mp4',
      'aac': 'audio/aac', 'ogg': 'audio/ogg',
      'mp4': 'video/mp4', 'mov': 'video/quicktime',
      'webm': 'video/webm', 'avi': 'video/x-msvideo',
    };
    return map[ext] ?? 'application/octet-stream';
  }
}