/// A calendar day without time, used for streak tracking.
class Day implements Comparable<Day> {
  const Day(this.year, this.month, this.day);

  factory Day.fromDateTime(DateTime dt) => Day(dt.year, dt.month, dt.day);

  factory Day.parse(String s) {
    final parts = s.split('-').map(int.parse).toList();
    return Day(parts[0], parts[1], parts[2]);
  }

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  int daysUntil(Day other) => other._utc.difference(_utc).inDays;

  @override
  int compareTo(Day other) => _utc.compareTo(other._utc);

  @override
  bool operator ==(Object other) =>
      other is Day &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

class StreakState {
  const StreakState({this.lastDay, this.current = 0, this.longest = 0});

  factory StreakState.fromJson(Map<String, dynamic> json) => StreakState(
    lastDay: json['lastDay'] == null ? null : Day.parse(json['lastDay']),
    current: json['current'] ?? 0,
    longest: json['longest'] ?? 0,
  );

  final Day? lastDay;
  final int current;
  final int longest;

  /// The streak as it should be shown on [today]: it is kept if the player
  /// practiced today or yesterday, otherwise it is broken.
  int currentOn(Day today) {
    if (lastDay == null) return 0;
    final gap = lastDay!.daysUntil(today);
    return gap <= 1 ? current : 0;
  }

  bool practicedOn(Day today) => lastDay == today;

  /// Registers a practice session on [today].
  StreakState recordPractice(Day today) {
    final last = lastDay;
    int next;
    if (last == null) {
      next = 1;
    } else {
      final gap = last.daysUntil(today);
      if (gap <= 0) {
        next = current == 0 ? 1 : current;
      } else if (gap == 1) {
        next = current + 1;
      } else {
        next = 1;
      }
    }
    return StreakState(
      lastDay: (last != null && last.compareTo(today) > 0) ? last : today,
      current: next,
      longest: next > longest ? next : longest,
    );
  }

  Map<String, dynamic> toJson() => {
    'lastDay': lastDay?.toString(),
    'current': current,
    'longest': longest,
  };
}
