/// One track of a role, for example Music or Poetry for a Performer, with
/// how many places are left in it.
class RoleTrack {
  final String name;

  /// The track's own limit, or null when it has none.
  final int? slots;

  /// Registrations that can still be made in this track right now: the
  /// smallest of the event's free seats, the role's free slots and the
  /// track's free slots.
  final int available;

  const RoleTrack({
    required this.name,
    required this.slots,
    required this.available,
  });

  bool get isFull => available == 0;
}

/// One role a participant can register as for an event, with its fee and
/// how many places are left.
///
/// Plain data class, like `Event`. It lives in `model/common` because
/// organizers also create and edit roles. It is the grouped view of the
/// rows of `event_role_availability`, which has one row per role, or per
/// track when the role has tracks.
class EventRole {
  /// Role name, display-ready, e.g. 'Participant' or 'Poster Presenter'.
  final String name;

  /// One line explaining the role. Null when the organizer left it out.
  final String? description;

  /// Fee in BDT. Zero means the role is free.
  final double price;

  /// The role's own limit when it has no tracks; null when it has none.
  final int? slots;

  /// Registrations that can still be made in this role right now (when it
  /// has no tracks; with tracks, read each track's own count).
  final int available;

  /// False once the event is cancelled or in the past.
  final bool eventOpen;

  /// The tracks the participant must choose from. Empty when the role has
  /// no tracks.
  final List<RoleTrack> tracks;

  const EventRole({
    required this.name,
    this.description,
    required this.price,
    required this.slots,
    required this.available,
    required this.eventOpen,
    this.tracks = const [],
  });

  /// True when registering as this role costs nothing.
  bool get isFree => price == 0;

  /// True when the participant must also choose a track.
  bool get hasTracks => tracks.isNotEmpty;

  /// Places left: for a role with tracks, the most any one track has.
  int get spotsLeft => hasTracks
      ? tracks.fold<int>(0, (most, t) => t.available > most ? t.available : most)
      : available;

  /// True when nobody can register as this role any more.
  bool get isFull => !eventOpen || spotsLeft == 0;

  /// True when the role has a limit of its own worth showing ("3 left").
  /// A role without tracks and without slots is only limited by the
  /// event's capacity, which Event Details already shows.
  bool get isLimited => !hasTracks && slots != null;

  /// Groups the rows of `event_role_availability` into roles, keeping
  /// their order. Rows of one role share its name; a row with a track
  /// name belongs to that track.
  static List<EventRole> fromRows(List<Map<String, dynamic>> rows) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      grouped.putIfAbsent(row['role_name'] as String, () => []).add(row);
    }

    return [
      for (final entry in grouped.entries)
        _fromGroup(entry.key, entry.value),
    ];
  }

  static EventRole _fromGroup(String name, List<Map<String, dynamic>> rows) {
    final first = rows.first;
    final hasTracks = first['track_name'] != null;

    return EventRole(
      name: name,
      description: first['description'] as String?,
      // NUMERIC can arrive as a number or as text, so convert through text.
      price: double.parse(first['price'].toString()),
      // With tracks, `slots` and `available` belong to each track.
      slots: hasTracks ? null : (first['slots'] as num?)?.toInt(),
      available: (first['available'] as num).toInt(),
      eventOpen: first['event_open'] as bool,
      tracks: hasTracks
          ? [
              for (final row in rows)
                RoleTrack(
                  name: row['track_name'] as String,
                  slots: (row['slots'] as num?)?.toInt(),
                  available: (row['available'] as num).toInt(),
                ),
            ]
          : const [],
    );
  }
}