import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class LocalStore {
  static const String storageKey = 'banlv_state_v1';

  Future<AppData?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final data = AppData.fromJson(decoded);
      if (data.shifts.isEmpty) return null;
      return data;
    } catch (error) {
      debugPrint('班刻：本地数据无法读取，已退回默认配置（$error）');
      return null;
    }
  }

  Future<void> save(AppData data) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(storageKey, jsonEncode(data.toJson()));
    if (!ok) throw StateError('Could not persist local schedule data');
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }
}

Color colorFromValue(int value) => Color(value);
