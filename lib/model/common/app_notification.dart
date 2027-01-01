/// One message in the notification list: either an announcement an
/// organizer or admin sent, or a notification the database created about
/// this user (registration confirmed, payment verified, ...). A row of the
/// `my_notifications` view.
class AppNotification {
  final String id;

  /// Where it came from: 'announcement' or 'notification'. Decides which
  /// function marks it as read.
  final String source;

  /// For an announcement its scope ('event' or 'club'); for a notification
  /// one of: registration_confirmed, registration_cancelled,
  /// refund_recorded, payment_verified, payment_rejected, event_reminder.
  final String kind;
  final String title;
  final String body;

  /// The event it is about, when there is one.
  final String? eventId;

  /// The registration it is about, when there is one.
  final String? registrationId;
  final DateTime createdAt;

  /// True once the user has opened it.
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.source,
    required this.kind,
    required this.title,
    required this.body,
    required this.eventId,
    required this.registrationId,
    required this.createdAt,
    required this.isRead,
  });

  bool get isAnnouncement => source == 'announcement';

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String,
      source: map['source'] as String,
      kind: map['kind'] as String,
      title: map['title'] as String,
      body: map['body'] as String,
      eventId: map['event_id'] as String?,
      registrationId: map['registration_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      isRead: map['is_read'] as bool,
    );
  }
}