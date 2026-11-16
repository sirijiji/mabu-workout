/// One recorded mabu hold.
class Session {
  final int? id;

  /// Local day of the hold, `'yyyy-MM-dd'`.
  final String date;

  /// Hold start, epoch milliseconds.
  final int startedAt;

  /// Held duration in seconds. Always > 0.
  final int seconds;

  const Session({
    this.id,
    required this.date,
    required this.startedAt,
    required this.seconds,
  });

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'date': date,
      'startedAt': startedAt,
      'seconds': seconds,
    };
  }

  static Session fromMap(Map<String, Object?> m) {
    return Session(
      id: m['id'] as int?,
      date: m['date'] as String,
      startedAt: m['startedAt'] as int,
      seconds: m['seconds'] as int,
    );
  }
}
