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
  Future<bool> pinStreak() async =>
      await channel.invokeMethod<bool>('pinStreakWidget') ?? false;
  Future<void> shareText(String text) =>
      channel.invokeMethod<void>('shareText', {'text': text});
  Future<bool> takeQuickAdd() async =>
      await channel.invokeMethod<bool>('takeQuickAdd') ?? false;
  Future<String?> takeIncomingLink() =>
      channel.invokeMethod<String>('takeIncomingLink');
  Future<Map<String, dynamic>> reminderSettings() async =>
      Map<String, dynamic>.from(
        await channel.invokeMapMethod<String, dynamic>('getDailyReminder') ??
            const {},
      );
  Future<void> setReminder(bool enabled, int hour, int minute) =>
      channel.invokeMethod<void>('setDailyReminder', {
        'enabled': enabled,
        'hour': hour,
        'minute': minute,
      });
  Future<bool> tutorialSeen() async =>
      (await SharedPreferences.getInstance()).getBool('tutorial_seen') ?? false;
  Future<void> markTutorialSeen() async {
    await (await SharedPreferences.getInstance()).setBool(
      'tutorial_seen',
      true,
    );
  }
}

