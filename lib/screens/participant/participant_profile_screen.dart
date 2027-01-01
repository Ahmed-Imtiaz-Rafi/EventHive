import 'package:event_hive/core/theme/app_theme.dart';
import 'package:event_hive/model/common/user_profile.dart';
import 'package:event_hive/provider/common/auth_provider.dart';
import 'package:event_hive/provider/common/notification_provider.dart';
import 'package:event_hive/provider/common/user_provider.dart';
import 'package:event_hive/provider/participant/event_provider.dart';
import 'package:event_hive/provider/participant/registration_draft_provider.dart';
import 'package:event_hive/widgets/common/tab_title_bar.dart';
import 'package:event_hive/widgets/common/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Profile tab: who the user is, a way to edit it, shortcuts, and Log out.
///
/// The card shows the full name (or the username while none is set) and
/// the email. The pencil opens the edit screen, where full name, phone,
/// student ID, department and picture can be changed. A reminder shows
/// while the profile lacks the student ID or department, because
/// registering needs both. Log out sits at the bottom, outside the
/// scrolling part, so it stays available even if the profile fails to load.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  /// Asks for confirmation, ends the session, and returns to the login
  /// screen.
  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Log out?',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: kTextMain,
          ),
        ),
        content: const Text(
          'You will need to sign in again to see your events.',
          style: TextStyle(fontSize: 14, color: kTextSub),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kDanger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    // The screen may have been closed while the dialog was open.
    if (confirmed != true || !context.mounted) return;

    // Kept now: the screen is gone by the time the session is cleaned up.
    final container = ProviderScope.containerOf(context);
    final auth = ref.read(authActionsProvider);

    try {
      await auth.signOut();
    } catch (e) {
      debugPrint('Sign out failed: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not log out. Please try again.')),
        );
      }
      return;
    }

    if (context.mounted) context.go('/login');

    // After the screens are gone, forget what belonged to this session, so
    // nothing of it reaches the next person who logs in on this device.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      container.invalidate(registrationDraftProvider);
      container.invalidate(searchQueryProvider);
      container.invalidate(selectedCategoryProvider);
      container.invalidate(upcomingEventsProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final unread = ref
        .watch(unreadNotificationsProvider)
        .maybeWhen(data: (n) => n, orElse: () => 0);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TabTitleBar(title: 'Profile'),
          const SizedBox(height: 16),
          Expanded(
            child: profile.when(
              // ---- Loading ----
              loading: () => const Center(child: CircularProgressIndicator()),

              // ---- Error ----
              // Details go to the console; the user sees a generic message.
              error: (e, _) {
                debugPrint('Failed to load profile: $e');
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Could not load your profile',
                        style: TextStyle(color: kTextSub),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => ref.invalidate(currentProfileProvider),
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
              data: (p) => ListView(
                children: [
                  _UserCard(
                    profile: p,
                    onEdit: () => context.push('/participant/profile/edit'),
                  ),
                  if (!p.isComplete) ...[
                    const SizedBox(height: 12),
                    _CompleteProfileNote(
                      onTap: () => context.push('/participant/profile/edit'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _MenuCard(
                    entries: [
                      _MenuEntry(
                        icon: Icons.confirmation_number_outlined,
                        title: 'My events / tickets',
                        onTap: () => context.go('/participant/my-events'),
                      ),
                      _MenuEntry(
                        icon: Icons.notifications_none_outlined,
                        title: 'Notifications',
                        badge: unread,
                        onTap: () => context.push('/participant/notifications'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ---- Log out ----
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => _logout(context, ref),
              icon: const Icon(Icons.logout, size: 20),
              label: const Text(
                'Log out',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: kDanger,
                side: const BorderSide(color: kDanger, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// User card
// ------------------------------------------------------------------

/// Avatar, name, email and the edit pencil.
class _UserCard extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEdit;

  const _UserCard({required this.profile, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Row(
        children: [
          // The profile picture, or a person icon until one is set.
          UserAvatar(path: profile.avatarPath, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Full name, or the username while none is set.
                Text(
                  profile.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: kTextMain,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: kTextSub),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 20, color: kTextSub),
          ),
        ],
      ),
    );
  }
}

/// Reminder shown while the student ID or department is missing.
class _CompleteProfileNote extends StatelessWidget {
  final VoidCallback onTap;
  const _CompleteProfileNote({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: kBorder,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, size: 18, color: kTextMain),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Add your student ID and department to register for events.',
                  style: TextStyle(fontSize: 13, color: kTextMain),
                ),
              ),
              Icon(Icons.chevron_right, color: kTextSub),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------
// Menu
// ------------------------------------------------------------------

/// One row of the menu.
class _MenuEntry {
  final IconData icon;
  final String title;

  /// Count shown in an amber badge; hidden when 0.
  final int badge;
  final VoidCallback onTap;

  const _MenuEntry({
    required this.icon,
    required this.title,
    this.badge = 0,
    required this.onTap,
  });
}

/// White card holding the menu rows, separated by thin lines.
class _MenuCard extends StatelessWidget {
  final List<_MenuEntry> entries;
  const _MenuCard({required this.entries});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            _MenuRow(entry: entries[i]),
            if (i < entries.length - 1)
              const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: kBorder,
              ),
          ],
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final _MenuEntry entry;
  const _MenuRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: entry.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(entry.icon, size: 20, color: kTextMain),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                entry.title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: kTextMain,
                ),
              ),
            ),
            if (entry.badge > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: kAmber,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${entry.badge}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(Icons.chevron_right, color: kTextSub),
          ],
        ),
      ),
    );
  }
}