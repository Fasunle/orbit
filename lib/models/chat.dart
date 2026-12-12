import 'dart:ui' show Color;

import 'json.dart';
import 'person.dart';

/// One row in the Chats list.
class ChatPreview {
  const ChatPreview({
    required this.personId,
    required this.name,
    required this.lastMessage,
    required this.lastAt,
    this.palette = 0,
    this.unread = 0,
    this.online = false,
  });

  final String personId;
  final String name;
  final String lastMessage;
  final DateTime lastAt;
  final int palette;
  final int unread;
  final bool online;

  String get initial => name.isEmpty ? '?' : name[0];
  List<Color> get colors => paletteFor(palette);

  factory ChatPreview.fromJson(Map<String, dynamic> j) {
    final id = j.str('personId');
    return ChatPreview(
      personId: id,
      name: j.str('name'),
      lastMessage: j.str('lastMessage'),
      lastAt: j.date('lastAt'),
      palette: j.intOr('palette', paletteFromId(id)),
      unread: j.intOr('unread', 0),
      online: j.boolOr('online', false),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.mine,
    required this.text,
    required this.sentAt,
  });

  final String id;
  final bool mine;
  final String text;
  final DateTime sentAt;

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j.str('id'),
        mine: j.boolOr('mine', false),
        text: j.str('text'),
        sentAt: j.date('sentAt'),
      );
}

/// "22:51" today, "Tue" this week, otherwise "14 Mar".
String chatTimeLabel(DateTime t, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) {
    return '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
  }
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  if (diff < 7) return days[t.weekday - 1];
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${t.day} ${months[t.month - 1]}';
}
