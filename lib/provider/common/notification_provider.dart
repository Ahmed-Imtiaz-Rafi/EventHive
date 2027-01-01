import 'package:event_hive/model/common/app_notification.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Everything the logged-in user may see, newest first: announcements
/// from organizers and admins plus the notifications the database creates
/// about this user, read from the `my_notifications` view. `autoDispose`
/// so it never shows another user's messages after a logout.
final myNotificationsProvider = FutureProvider.autoDispose<
  List<AppNotification>
>((ref) async {
  final rows = await Supabase.instance.client
      .from('my_notifications')
      .select()
      .order('created_at', ascending: false);

  return (rows as List)
      .map((row) => AppNotification.fromMap(row as Map<String, dynamic>))
      .toList();
});

/// How many messages the logged-in user has not read yet. Used by the
/// badges on Home and Profile.
final unreadNotificationsProvider = FutureProvider.autoDispose<int>((
  ref,
) async {
  final rows = await Supabase.instance.client
      .from('my_notifications')
      .select('id')
      .eq('is_read', false);

  return (rows as List).length;
});

/// Things the user can do to a notification.
class NotificationActions {
  /// Records that the user has read [item]. Announcements and
  /// notifications use different functions. Not important enough to
  /// bother the user if it fails, so errors only go to the console.
  Future<void> markRead(AppNotification item) async {
    try {
      final client = Supabase.instance.client;
      if (item.isAnnouncement) {
        await client.rpc(
          'mark_announcement_read',
          params: {'p_announcement_id': item.id},
        );
      } else {
        await client.rpc(
          'mark_notification_read',
          params: {'p_notification_id': item.id},
        );
      }
    } catch (e) {
      debugPrint('Could not mark the message as read: $e');
    }
  }
}

final notificationActionsProvider = Provider<NotificationActions>(
  (ref) => NotificationActions(),
);