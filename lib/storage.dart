import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class Storage {
  static const _key = 'goal_data';
  static const channel = MethodChannel('goal_widget/native');
  Future<GoalData> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(_key);
    return raw == null
        ? GoalData.empty()
        : GoalData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> save(GoalData data) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, jsonEncode(data.toJson()))) {
      throw StateError('Could not save your changes.');
    }
    await channel.invokeMethod<void>('updateWidget');
  }

  Future<bool> pin() async =>
      await channel.invokeMethod<bool>('pinWidget') ?? false;
  Future<bool> takeQuickAdd() async =>
      await channel.invokeMethod<bool>('takeQuickAdd') ?? false;
}
