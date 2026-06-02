import 'dart:typed_data';

enum MessageRole { user, ai }

class ChatAttachment {
  final String name;
  final String category;
  final Uint8List? bytes;
  final String? url;

  ChatAttachment({
    required this.name,
    required this.category,
    this.bytes,
    this.url,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'url': url,
    };
  }

  factory ChatAttachment.fromMap(Map<String, dynamic> map) {
    return ChatAttachment(
      name: map['name'] ?? '',
      category: map['category'] ?? 'file',
      url: map['url'],
    );
  }
}

class Message {
  final String text;
  final String? aiText;
  final MessageRole role;
  final List<ChatAttachment> attachments;

  Message({
    required this.text,
    this.aiText,
    required this.role,
    this.attachments = const [],
  });
}