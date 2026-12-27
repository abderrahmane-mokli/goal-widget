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
  const GoalData(this.goals, this.categories, this.tasks);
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
    );
  }
  Map<String, dynamic> toJson() => {
    'goals': goals.map((e) => e.toJson()).toList(),
    'categories': categories.map((e) => e.toJson()).toList(),
    'tasks': tasks.map((e) => e.toJson()).toList(),
  };
}

