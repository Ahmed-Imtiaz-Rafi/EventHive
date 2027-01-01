import 'package:event_hive/model/common/event_role.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The roles one event offers, with fees, tracks and how many places are
/// left, read from the `event_role_availability` view.
///
/// Only roles the organizer listed can be taken; price 0 means free. A
/// `.family` provider takes the event's id, and it is `autoDispose` so the
/// counts are fresh every time the screen is opened. Sorted by name (and
/// track name) because the tables have no order column.
final eventRolesProvider = FutureProvider.autoDispose
    .family<List<EventRole>, String>((ref, eventId) async {
      final rows = await Supabase.instance.client
          .from('event_role_availability')
          .select()
          .eq('event_id', eventId)
          .order('role_name', ascending: true)
          .order('track_name', ascending: true);

      return EventRole.fromRows((rows as List).cast<Map<String, dynamic>>());
    });