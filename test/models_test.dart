import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:goal_widget/models.dart';

void main() {
  test('goal, categories and task round-trip through shared JSON', () {
    final original = GoalData(
      Goal('Run a marathon', 'Stay healthy', '2026-12-31'),
      List.of(Category.defaults),
      [const Task('1', 'Run 5 km', 'health', false, '2026-12-26')],
    );
    final restored = GoalData.fromJson(
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
    );
    expect(restored.goal.why, 'Stay healthy');
    expect(restored.categories.length, 5);
    expect(restored.tasks.single.copy(isCompleted: true).isCompleted, isTrue);
    expect(dayKey(DateTime(2026, 1, 2)), '2026-01-02');
  });
}
