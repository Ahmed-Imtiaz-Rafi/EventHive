import 'package:event_hive/core/theme/app_theme.dart';
import 'package:event_hive/core/utils/time_ago.dart';
import 'package:event_hive/model/common/app_notification.dart';
import 'package:event_hive/provider/common/notification_provider.dart';
import 'package:event_hive/widgets/common/app_header_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Everything sent to this user, newest first: announcements from
/// organizers and admins, and messages the database creates by itself
/// (registration confirmed or cancelled, payment verified or rejected,
/// refund sent, event reminder).
///
/// Unread ones have an amber dot. Tapping one marks it as read, which also
/// lowers the badges on Home and Profile, and opens what it is about: the
/// registration or the event. Pulling the list down fetches fresh data.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  /// Where tapping [item] leads, or null when it is not about anything
  /// specific (a message from a club).
  String? _routeFor(AppNotification item) {
    if (item.registrationId != null) {
      return '/participant/my-events/registration/${item.registrationId}';
    }
    if (item.eventId != null) return '/participant/event/${item.eventId}';
    return null;
  }

  /// Marks [item] as read, refreshes everything that counts them, and
  /// opens what it is about.
  Future<void> _open(BuildContext context, AppNotification item) async {
    // Kept now: the screen may be gone when the request finishes, and a
    // disposed screen's own ref must not be used.
    final container = ProviderScope.containerOf(context);

    if (!item.isRead) {
      await container.read(notificationActionsProvider).markRead(item);
      container.invalidate(myNotificationsProvider);
      container.invalidate(unreadNotificationsProvider);
    }

    if (!context.mounted) return;
    final route = _routeFor(item);
    if (route != null) context.push(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final request = ref.watch(myNotificationsProvider);

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppHeaderBar(
                title: 'Notifications',
                fallbackRoute: '/participant/home',
              ),
              const SizedBox(height: 16),
              Expanded(
                child: request.when(
                  // ---- Loading ----
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),

                  // ---- Error ----
                  // Details go to the console; the user sees a generic message.
                  error: (e, _) {
                    debugPrint('Failed to load notifications: $e');
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Could not load notifications',
                            style: TextStyle(color: kTextSub),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () =>
                                ref.invalidate(myNotificationsProvider),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kNavy,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  },

                  // ---- Data ----
                  data: (list) => RefreshIndicator(
                    color: kNavy,
                    onRefresh: () {
                      // The badges reload too.
                      ref.invalidate(unreadNotificationsProvider);
                      // Returned, so the spinner stays until the list is back.
                      return ref.refresh(myNotificationsProvider.future);
                    },
                    child: list.isEmpty
                        // A scrollable message, so pull-to-refresh still works.
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 48),
                              Center(
                                child: Text(
                                  'No notifications yet.',
                                  style: TextStyle(color: kTextSub),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 16),
                            itemCount: list.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, i) => _NotificationCard(
                              item: list[i],
                              onTap: () => _open(context, list[i]),
                            ),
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
}

/// The colored square on a message: its icon and colors, by kind.
({IconData icon, Color background, Color foreground}) _visualFor(String kind) {
  switch (kind) {
    case 'registration_confirmed':
      return (icon: Icons.check, background: kSuccessSurface, foreground: kSuccess);
    case 'registration_cancelled':
      return (icon: Icons.close, background: kDangerSurface, foreground: kDanger);
    case 'payment_rejected':
      return (
        icon: Icons.error_outline,
        background: kDangerSurface,
        foreground: kDanger,
      );
    case 'payment_verified':
      return (
        icon: Icons.payments_outlined,
        background: kAmberSurface,
        foreground: kAmber,
      );
    case 'refund_recorded':
      return (
        icon: Icons.currency_exchange,
        background: kAmberSurface,
        foreground: kAmber,
      );
    case 'event_reminder':
      return (icon: Icons.event_outlined, background: kInfoSurface, foreground: kInfo);
    default:
      // Announcements from organizers, admins and clubs.
      return (
        icon: Icons.campaign_outlined,
        background: kBorder,
        foreground: kTextMain,
      );
  }
}

/// One message: a colored icon, title, text, how long ago, and an amber
/// dot while unread.
class _NotificationCard extends StatelessWidget {
  final AppNotification item;
  final VoidCallback onTap;

  const _NotificationCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final visual = _visualFor(item.kind);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Icon square ----
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: visual.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(visual.icon, size: 20, color: visual.foreground),
              ),
              const SizedBox(width: 12),

              // ---- Title, text, time ----
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: kTextMain,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.body,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: kTextSub,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      timeAgo(item.createdAt),
                      style: const TextStyle(fontSize: 11, color: kTextSub),
                    ),
                  ],
                ),
              ),

              // Unread marker.
              if (!item.isRead) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: const BoxDecoration(
                    color: kAmber,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}