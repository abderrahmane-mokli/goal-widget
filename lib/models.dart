String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class Goal {
  final String title, why, targetDate;
  const Goal(this.title, this.why, this.targetDate);
  factory Goal.empty() => Goal('', '', '${DateTime.now().year}-12-31');
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        j['title'] as String? ?? '',
        j['why'] as String? ?? '',
        j['targetDate'] as String? ?? Goal.empty().targetDate,
      );
  Map<String, dynamic> toJson() => {
        'title': title,
        'why': why,
        'targetDate': targetDate,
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
  final String id, title, categoryId, date;
  final bool isCompleted;
  const Task(this.id, this.title, this.categoryId, this.isCompleted, this.date);
  Task copy({String? title, String? categoryId, bool? isCompleted}) => Task(
        id,
        title ?? this.title,
        categoryId ?? this.categoryId,
        isCompleted ?? this.isCompleted,
        date,
      );
  factory Task.fromJson(Map<String, dynamic> j) => Task(
        j['id'] as String,
        j['title'] as String,
        j['categoryId'] as String,
        j['isCompleted'] as bool,
        j['date'] as String,
      );
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'categoryId': categoryId,
        'isCompleted': isCompleted,
        'date': date,
      };
}

class GoalData {
  final Goal goal;
  final List<Category> categories;
  final List<Task> tasks;
  const GoalData(this.goal, this.categories, this.tasks);
  factory GoalData.empty() =>
      GoalData(Goal.empty(), List.of(Category.defaults), []);
  factory GoalData.fromJson(Map<String, dynamic> j) => GoalData(
        Goal.fromJson(j['goal'] as Map<String, dynamic>),
        (j['categories'] as List)
            .map((e) => Category.fromJson(e as Map<String, dynamic>))
            .toList(),
        (j['tasks'] as List)
            .map((e) => Task.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
  Map<String, dynamic> toJson() => {
        'goal': goal.toJson(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
      };
}
