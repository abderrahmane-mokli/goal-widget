String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class Goal {
  final String title, why, targetDate, id;
  final double targetValue, currentValue;
  final String unit;
  const Goal(
    this.title,
    this.why,
    this.targetDate, [
    this.id = "",
    this.targetValue = 100,
    this.currentValue = 0,
    this.unit = '%',
  ]);
  factory Goal.empty() => Goal('', '', '${DateTime.now().year}-12-31');
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
    j['title'] as String? ?? '',
    j['why'] as String? ?? '',
    j['targetDate'] as String? ?? Goal.empty().targetDate,
    j['id'] as String? ?? 'legacy',
    (j['targetValue'] as num?)?.toDouble() ?? 100,
    (j['currentValue'] as num?)?.toDouble() ?? 0,
    j['unit'] as String? ?? '%',
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'why': why,
    'targetDate': targetDate,
    'targetValue': targetValue,
    'currentValue': currentValue,
    'unit': unit,
  };
}

class Category {
  final String id, name, colorHex;
  const Category(this.id, this.name, this.colorHex);
  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(j['id'] as String, j['name'] as String, j['colorHex'] as String);
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'colorHex': colorHex,
  };
  static const defaults = [
    Category('health', 'Health', '#168579'),
    Category('career', 'Career', '#4969C4'),
    Category('finance', 'Finance', '#A16B19'),
    Category('focus', 'Deep Work', '#8055B5'),
    Category('personal', 'Personal', '#B64E73'),
  ];
}

class Task {
  final String id, title, categoryId, date, goalId;
  final bool isCompleted;
  final int repeatDays;
  final List<String> completedDates;
  const Task(
    this.id,
    this.title,
    this.categoryId,
    this.isCompleted,
    this.date, {
    this.goalId = '',
    this.repeatDays = 0,
    this.completedDates = const [],
  });
  bool dueOn(String day) {
    if (day.compareTo(date) < 0) return false;
    if (repeatDays == 0) return day == date;
    final start = DateTime.parse(date);
    final end = DateTime.parse(day);
    final days = DateTime.utc(
      end.year,
      end.month,
      end.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    return days % repeatDays == 0;
  }

  bool completedOn(String day) =>
      completedDates.contains(day) || (day == date && isCompleted);
  Task toggleOn(String day) {
    final dates = List<String>.of(completedDates)..remove(day);
    if (!completedOn(day)) dates.add(day);
    return Task(
      id,
      title,
      categoryId,
      false,
      date,
      goalId: goalId,
      repeatDays: repeatDays,
      completedDates: [
        if (isCompleted && day != date && !dates.contains(date)) date,
        ...dates,
      ],
    );
  }

  Task copy({
    String? title,
    String? categoryId,
    String? goalId,
    int? repeatDays,
  }) => Task(
    id,
    title ?? this.title,
    categoryId ?? this.categoryId,
    isCompleted,
    date,
    goalId: goalId ?? this.goalId,
    repeatDays: repeatDays ?? this.repeatDays,
    completedDates: completedDates,
  );
  factory Task.fromJson(Map<String, dynamic> j) => Task(
    j['id'] as String,
    j['title'] as String,
    j['categoryId'] as String,
    j['isCompleted'] as bool? ?? false,
    j['date'] as String,
    goalId: j['goalId'] as String? ?? '',
    repeatDays: j['repeatDays'] as int? ?? 0,
    completedDates: (j['completedDates'] as List? ?? []).cast<String>(),
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'categoryId': categoryId,
    'isCompleted': isCompleted,
    'date': date,
    'goalId': goalId,
    'repeatDays': repeatDays,
    'completedDates': completedDates,
  };
}

class GoalData {
  final List<Goal> goals;
  final List<Category> categories;
  final List<Task> tasks;
  final List<LocalRoom> rooms;
  final String activeRoomId;
  const GoalData(
    this.goals,
    this.categories,
    this.tasks, {
    this.rooms = const [],
    this.activeRoomId = '',
  });
  factory GoalData.empty() => GoalData([], List.of(Category.defaults), []);
  factory GoalData.fromJson(Map<String, dynamic> j) {
    final goals =
        j['goals'] as List? ??
        [
          if ((j['goal'] as Map?)?['title'] != null &&
              (j['goal'] as Map)['title'] != '')
            j['goal'],
        ];
    return GoalData(
      goals.map((e) => Goal.fromJson(e as Map<String, dynamic>)).toList(),
      (j['categories'] as List)
          .map((e) => Category.fromJson(e as Map<String, dynamic>))
          .toList(),
      (j['tasks'] as List).map((e) {
        final task = Task.fromJson(e as Map<String, dynamic>);
        return !e.containsKey('goalId') && goals.isNotEmpty
            ? task.copy(goalId: 'legacy')
            : task;
      }).toList(),
      rooms: (j['rooms'] as List? ?? [])
          .map((e) => LocalRoom.fromJson(e as Map<String, dynamic>))
          .toList(),
      activeRoomId: j['activeRoomId'] as String? ?? '',
    );
  }
  Map<String, dynamic> toJson() => {
    'goals': goals.map((e) => e.toJson()).toList(),
    'categories': categories.map((e) => e.toJson()).toList(),
    'tasks': tasks.map((e) => e.toJson()).toList(),
    'streakStats': streakStats.toJson(),
    'rooms': rooms.map((r) => r.toJson()).toList(),
    'activeRoomId': activeRoomId,
  };

  StreakStats get streakStats => StreakStats.calculate(tasks, DateTime.now());
}

class LocalRoom {
  final String id, name, goalTitle, memberName, updatedAt, unit;
  final double progress, target;
  final int perfectDays, streak;
  final bool isOwner;
  const LocalRoom(
    this.id,
    this.name,
    this.goalTitle,
    this.memberName,
    this.updatedAt,
    this.progress,
    this.target,
    this.unit,
    this.perfectDays,
    this.streak, {
    this.isOwner = false,
  });
  factory LocalRoom.fromJson(Map<String, dynamic> j) => LocalRoom(
    j['id'] as String,
    j['name'] as String,
    j['goalTitle'] as String,
    j['memberName'] as String? ?? 'Member',
    j['updatedAt'] as String,
    (j['progress'] as num).toDouble(),
    (j['target'] as num).toDouble(),
    j['unit'] as String? ?? '%',
    j['perfectDays'] as int? ?? 0,
    j['streak'] as int? ?? 0,
    isOwner: j['isOwner'] as bool? ?? false,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'goalTitle': goalTitle,
    'memberName': memberName,
    'updatedAt': updatedAt,
    'progress': progress,
    'target': target,
    'unit': unit,
    'perfectDays': perfectDays,
    'streak': streak,
    'isOwner': isOwner,
  };
}

class StreakStats {
  final List<String> perfectDayDates;
  final int perfectDaysCount, currentPerfectStreak, bestPerfectStreak;
  const StreakStats(
    this.perfectDayDates,
    this.perfectDaysCount,
    this.currentPerfectStreak,
    this.bestPerfectStreak,
  );

  factory StreakStats.calculate(List<Task> tasks, DateTime now) {
    if (tasks.isEmpty) return const StreakStats([], 0, 0, 0);
    final first = tasks
        .map((t) => DateTime.parse(t.date))
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final today = DateTime(now.year, now.month, now.day);
    final perfect = <String>[];
    for (
      var day = DateTime(first.year, first.month, first.day);
      !day.isAfter(today);
      day = day.add(const Duration(days: 1))
    ) {
      final key = dayKey(day);
      final due = tasks.where((t) => t.dueOn(key)).toList();
      if (due.isNotEmpty && due.every((t) => t.completedOn(key))) {
        perfect.add(key);
      }
    }
    var streak = 0;
    var cursor = perfect.isNotEmpty && perfect.last == dayKey(today)
        ? today
        : today.subtract(const Duration(days: 1));
    while (perfect.contains(dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var best = 0, run = 0;
    for (
      var day = DateTime(first.year, first.month, first.day);
      !day.isAfter(today);
      day = day.add(const Duration(days: 1))
    ) {
      if (perfect.contains(dayKey(day))) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return StreakStats(
      List.unmodifiable(perfect),
      perfect.length,
      streak,
      best,
    );
  }

  Map<String, dynamic> toJson() => {
    'perfectDayDates': perfectDayDates,
    'perfectDaysCount': perfectDaysCount,
    'currentPerfectStreak': currentPerfectStreak,
    'bestPerfectStreak': bestPerfectStreak,
  };
}

