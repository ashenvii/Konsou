/// What the user is doing with an entry. [value] is what the record stores,
/// MAL's own words, so import and export match.
enum EntryStatus {
  watching('watching', 'Watching'),
  planned('plan_to_watch', 'Planned'),
  completed('completed', 'Completed'),
  onHold('on_hold', 'On hold'),
  dropped('dropped', 'Dropped'),
  rewatching('rewatching', 'Rewatching');

  const EntryStatus(this.value, this.label);

  final String value;

  /// The word the screens show.
  final String label;

  /// Watching or rewatching: the two that count as watching now.
  bool get isWatching => this == watching || this == rewatching;

  static EntryStatus parse(String stored) =>
      values.firstWhere((status) => status.value == stored);
}

/// The statuses the user picks from, in the order every menu and keys 1 to 5
/// have them. Rewatching is not one: it only follows a finished title.
const pickableStatuses = [
  EntryStatus.watching,
  EntryStatus.planned,
  EntryStatus.completed,
  EntryStatus.onHold,
  EntryStatus.dropped,
];
