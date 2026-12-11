import 'supabase_service.dart';

/// Chat and Notifications module (report, 5.2): rooms identified by the
/// profile identifiers of the two participants; messages and notifications
/// delivered through Supabase Realtime so both parties receive updates at
/// once (UC-CM-01).
class ChatService {
  final _client = SupabaseService.client;

  Future<String> ensureRoom({
    required String studentId,
    required String supervisorId,
  }) async {
    final existing = await _client
        .from('chat_rooms')
        .select('id')
        .eq('student_id', studentId)
        .eq('supervisor_id', supervisorId)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;

    final created = await _client
        .from('chat_rooms')
        .insert({'student_id': studentId, 'supervisor_id': supervisorId})
        .select('id')
        .single();
    return created['id'] as String;
  }

  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String content,
  }) async {
    await _client.from('chat_messages').insert({
      'room_id': roomId,
      'sender_id': senderId,
      'content': content,
    });
    await _client
        .from('chat_rooms')
        .update({'last_message': content, 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', roomId);
  }

  /// Realtime message stream for a given room (UC-CM-01, step 3-4).
  Stream<List<Map<String, dynamic>>> watchMessages(String roomId) {
    return _client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at');
  }

  Stream<List<Map<String, dynamic>>> watchNotifications(String userId) {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false);
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }
}
