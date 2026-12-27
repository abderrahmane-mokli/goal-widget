import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:goal_widget/models.dart';

void main() {
  test('goal, categories and task round-trip through shared JSON', () {
    final original = GoalData(
      [Goal('Run a marathon', 'Stay healthy', '2026-12-31', 'g1')],
      List.of(Category.defaults),
      [const Task('1', 'Run 5 km', 'health', false, '2026-12-26')],
    );
    final restored = GoalData.fromJson(
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
    );
    expect(restored.goals.single.why, 'Stay healthy');
    expect(restored.categories.length, 5);
    expect(
      restored.tasks.single.toggleOn('2026-12-26').completedOn('2026-12-26'),
      isTrue,
    );
    expect(dayKey(DateTime(2026, 1, 2)), '2026-01-02');
  });

  test('recurrence resets each occurrence and respects the interval', () {
    final task = Task(
      '1',
      'Run',
      'health',
      false,
      '2026-12-26',
      goalId: 'g1',
      repeatDays: 2,
    );
    final checked = task.toggleOn('2026-12-26');
    expect(checked.dueOn('2026-12-27'), isFalse);
    expect(checked.dueOn('2026-12-28'), isTrue);
    expect(checked.completedOn('2026-12-28'), isFalse);
    expect(checked.toggleOn('2026-12-26').completedOn('2026-12-26'), isFalse);
  });

  test('legacy goal and completed task migrate without losing progress', () {
    final data = GoalData.fromJson({
      'goal': {'title': 'Run', 'why': '', 'targetDate': '2026-12-31'},
      'categories': [Category.defaults.first.toJson()],
      'tasks': [
        {
          'id': '1',
          'title': 'Run',
          'categoryId': 'health',
          'date': '2026-12-26',
          'isCompleted': true,
        },
      ],
    });
    expect(data.goals.single.id, 'legacy');
    expect(data.tasks.single.goalId, 'legacy');
    expect(data.tasks.single.completedOn('2026-12-26'), isTrue);
  });

  test('perfect-day stats count completed scheduled days and streaks', () {
    final task = Task(
      '1',
      'Run',
      'health',
      false,
      '2025-01-01',
      repeatDays: 1,
      completedDates: const ['2025-01-01', '2025-01-02'],
    );
    final stats = StreakStats.calculate([task], DateTime(2025, 1, 2));
    expect(stats.perfectDaysCount, 2);
    expect(stats.currentPerfectStreak, 2);
    expect(stats.bestPerfectStreak, 2);
    expect(stats.perfectDayDates, ['2025-01-01', '2025-01-02']);
  });
}

