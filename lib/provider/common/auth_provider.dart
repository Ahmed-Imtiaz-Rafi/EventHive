import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// What a signed-in user can do to their own session.
class AuthActions {
  /// Ends the session on this device. The caller sends the user back to
  /// the login screen afterwards.
  Future<void> signOut() => Supabase.instance.client.auth.signOut();
}

final authActionsProvider = Provider<AuthActions>((ref) => AuthActions());