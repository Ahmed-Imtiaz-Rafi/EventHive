import 'package:event_hive/core/theme/app_theme.dart';
import 'package:event_hive/provider/participant/registration_draft_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// A close (✕) button for the registration steps that are not saved yet.
///
/// It asks whether the student really wants to stop. On "Leave" the
/// choices made so far are forgotten and the app goes to Home, instead of
/// making the student press Back several times.
class LeaveRegistrationButton extends ConsumerWidget {
  const LeaveRegistrationButton({super.key});

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: kSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Leave registration?',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: kTextMain,
          ),
        ),
        content: const Text(
          'Your choices so far will not be saved. You can start again from '
          'the event page.',
          style: TextStyle(fontSize: 14, color: kTextSub),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep going'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: kDanger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    // The screen may have been closed while the dialog was open.
    if (leave != true || !context.mounted) return;

    // Kept now: the screen is gone by the time the choices are cleared.
    final draft = ref.read(registrationDraftProvider.notifier);
    context.go('/participant/home');
    WidgetsBinding.instance.addPostFrameCallback((_) => draft.clear());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Leave registration',
      onPressed: () => _leave(context, ref),
      icon: const Icon(Icons.close, color: Colors.white),
    );
  }
}