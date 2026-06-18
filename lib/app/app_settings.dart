import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  static const _seedColorKey = 'seed_color';
  static const _questionCountKey = 'question_count';
  static const _secondsPerQuestionKey = 'seconds_per_question';
  static const _dailyGoalMinutesKey = 'daily_goal_minutes';
  static const _seenOnboardingKey = 'seen_onboarding';

  Color seedColor = const Color(0xFF8B5CF6);
  int questionCount = 20;
  int secondsPerQuestion = 60;
  int dailyGoalMinutes = 30;
  bool hasSeenOnboarding = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    seedColor = Color(prefs.getInt(_seedColorKey) ?? seedColor.toARGB32());
    questionCount = prefs.getInt(_questionCountKey) ?? questionCount;
    secondsPerQuestion =
        prefs.getInt(_secondsPerQuestionKey) ?? secondsPerQuestion;
    dailyGoalMinutes = prefs.getInt(_dailyGoalMinutesKey) ?? dailyGoalMinutes;
    hasSeenOnboarding = prefs.getBool(_seenOnboardingKey) ?? false;
  }

  Future<void> updateSeedColor(Color value) async {
    seedColor = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_seedColorKey, value.toARGB32());
    notifyListeners();
  }

  Future<void> updateQuestionCount(int value) async {
    questionCount = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_questionCountKey, value);
    notifyListeners();
  }

  Future<void> updateSecondsPerQuestion(int value) async {
    secondsPerQuestion = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_secondsPerQuestionKey, value);
    notifyListeners();
  }

  Future<void> updateDailyGoalMinutes(int value) async {
    dailyGoalMinutes = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_dailyGoalMinutesKey, value);
    notifyListeners();
  }

  Future<void> markOnboardingSeen() async {
    hasSeenOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenOnboardingKey, true);
    notifyListeners();
  }
}
