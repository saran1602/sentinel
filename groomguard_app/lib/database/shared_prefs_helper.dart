import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class SharedPrefsHelper {
  static Future<void> saveAlert({
    required String title,
    required String reason,
    required String riskLevel,
    required String category,
    String? normalizedSubstance,
    String? intentContext,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> alertsStringList = prefs.getStringList('alerts') ?? [];
    
    Map<String, dynamic> alert = {
      'title': title,
      'reason': reason,
      'risk_level': riskLevel,
      'category': category,
      'normalized_substance': normalizedSubstance,
      'intent_context': intentContext,
      'time': DateTime.now().toIso8601String(),
    };
    
    alertsStringList.insert(0, jsonEncode(alert));
    await prefs.setStringList('alerts', alertsStringList);
  }

  static Future<List<Map<String, dynamic>>> getAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> alertsStringList = prefs.getStringList('alerts') ?? [];
    return alertsStringList.map((str) => jsonDecode(str) as Map<String, dynamic>).toList();
  }

  static Future<int> getCriticalStrikes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('critical_strikes') ?? 0;
  }

  static Future<void> incrementCriticalStrikes() async {
    final prefs = await SharedPreferences.getInstance();
    int strikes = (prefs.getInt('critical_strikes') ?? 0) + 1;
    await prefs.setInt('critical_strikes', strikes);
  }

  static Future<void> resetCriticalStrikes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('critical_strikes', 0);
  }
}
