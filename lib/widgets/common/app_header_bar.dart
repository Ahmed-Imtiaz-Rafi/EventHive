import 'package:event_hive/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Navy bar at the top of a screen: a back arrow, a title and, optionally,
/// a button on the right.
///
/// Shared by every screen that has a back button. [fallbackRoute] is
/// where Back goes when there is no previous screen (for example after
/// a browser refresh, when the navigation stack is empty). [trailing] is
/// shown at the right end, for example a close button.
class AppHeaderBar extends StatelessWidget {
  final String title;
  final String fallbackRoute;
  final Widget? trailing;

  const AppHeaderBar({
    super.key,
    required this.title,
    required this.fallbackRoute,
    this.trailing,
  });

  /// Goes back to the previous screen, or to [fallbackRoute] if there
  /// is none, instead of doing nothing.
  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(fallbackRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: kNavy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _goBack(context),
            icon: const Icon(Icons.chevron_left, color: Colors.white),
          ),
          // Expanded pushes the trailing button to the right end.
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'serif',
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}