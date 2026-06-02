import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/chat_session.dart';
import '../models/message.dart';
import 'auth_provider.dart';
import 'chat_provider.dart';

final activeSessionIdProvider = StateProvider<String?>((ref) => null);

final chatHistoryProvider =
StateNotifierProvider<ChatHistoryNotifier, List<ChatSession>>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull?.uid;
  return ChatHistoryNotifier(ref, uid);
});

class ChatHistoryNotifier extends StateNotifier<List<ChatSession>> {
  final Ref ref;
  final String? _uid;
  final _uuid = const Uuid();

  ChatHistoryNotifier(this.ref, this._uid) : super([]) {
    Future.microtask(() {
      if (!mounted) return;
      ref.read(activeSessionIdProvider.notifier).state = null;
      ref.read(chatProvider.notifier).loadSession([]);
    });
    if (_uid != null) _loadSessions();
  }

  CollectionReference<Map<String, dynamic>>? get _sessionsRef {
    if (_uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('sessions');
  }

  Future<void> _loadSessions() async {
    try {
      final snapshot = await _sessionsRef!
          .orderBy('updated_at', descending: true)
          .limit(100)
          .get();

      if (!mounted) return;

      final sessions = snapshot.docs.map((doc) {
        final data = doc.data();
        final rawMessages = data['messages'] as List<dynamic>? ?? [];
        final messages = rawMessages.map((m) {
          final map = m as Map<String, dynamic>;

          final rawAttachments = map['attachments'] as List<dynamic>? ?? [];
          final attachments = rawAttachments.map((a) {
            return ChatAttachment.fromMap(a as Map<String, dynamic>);
          }).toList();

          return Message(
            text: map['text'] as String? ?? '',
            aiText: map['ai_text'] as String?,
            role: map['role'] == 'user' ? MessageRole.user : MessageRole.ai,
            attachments: attachments,
          );
        }).toList();

        return ChatSession(
          id: data['id'] as String? ?? doc.id,
          title: data['title'] as String? ?? 'Chat',
          messages: messages,
          createdAt:
          (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();

      state = sessions;
    } catch (_) {}
  }

  Future<void> _saveSession(ChatSession session) async {
    try {
      final messages = session.messages.map((m) => {
        'text': m.text.length > 8000
            ? '${m.text.substring(0, 8000)}…[truncated]'
            : m.text,
        'ai_text': m.aiText,
        'role': m.role == MessageRole.user ? 'user' : 'ai',
        'attachments': m.attachments.map((a) => a.toMap()).toList(),
      }).toList();

      await _sessionsRef?.doc(session.id).set({
        'id': session.id,
        'title': session.title,
        'created_at': Timestamp.fromDate(session.createdAt),
        'updated_at': FieldValue.serverTimestamp(),
        'messages': messages,
      });
    } catch (_) {}
  }

  Future<void> _deleteSessionDoc(String id) async {
    try {
      await _sessionsRef?.doc(id).delete();
    } catch (_) {}
  }

  String createNewSession([String? initialMessage]) {
    final newId = _uuid.v4();
    final title = initialMessage != null
        ? (initialMessage.length > 30
        ? '${initialMessage.substring(0, 30)}…'
        : initialMessage)
        : 'New chat';

    final newSession = ChatSession(
      id: newId,
      title: title,
      messages: [],
      createdAt: DateTime.now(),
    );

    state = [newSession, ...state];
    ref.read(activeSessionIdProvider.notifier).state = newId;
    ref.read(chatProvider.notifier).loadSession([]);
    _saveSession(newSession);
    return newId;
  }

  void updateActiveSessionMessages(List<Message> messages) {
    final activeId = ref.read(activeSessionIdProvider);
    if (activeId == null) return;

    ChatSession? updated;
    state = state.map((session) {
      if (session.id != activeId) return session;

      String title = session.title;
      if ((title == 'New chat' || title == 'Yangi chat') && messages.isNotEmpty) {
        final firstUserText = messages.first.role == MessageRole.user ? messages.first.text : null;
        if (firstUserText != null && firstUserText.isNotEmpty) {
          title = firstUserText.length > 30 ? '${firstUserText.substring(0, 30)}…' : firstUserText;
        }
      }

      updated = session.copyWith(messages: messages, title: title);
      return updated!;
    }).toList();

    if (updated != null) _saveSession(updated!);
  }

  void updateSessionTitle(String id, String newTitle) {
    ChatSession? updated;
    state = state.map((session) {
      if (session.id == id) {
        updated = session.copyWith(title: newTitle);
        return updated!;
      }
      return session;
    }).toList();

    if (updated != null) _saveSession(updated!);
  }

  void switchSession(String id) {
    final idx = state.indexWhere((s) => s.id == id);
    if (idx < 0) return;
    ref.read(activeSessionIdProvider.notifier).state = id;
    ref.read(chatProvider.notifier).loadSession(state[idx].messages);
  }

  void deleteSession(String id) {
    state = state.where((s) => s.id != id).toList();
    _deleteSessionDoc(id);
    if (ref.read(activeSessionIdProvider) == id) {
      if (state.isNotEmpty) {
        switchSession(state.first.id);
      } else {
        ref.read(activeSessionIdProvider.notifier).state = null;
        ref.read(chatProvider.notifier).loadSession([]);
      }
    }
  }
}