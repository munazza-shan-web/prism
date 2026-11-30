import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/levels.dart';

class Profile extends ChangeNotifier {
  Profile(this.preferences) {
    try {
      final data = jsonDecode(preferences.getString(key) ?? '{}');
      if (data is Map<String, dynamic>) {
        final levels = data['completed'];
        if (levels is List) {
          _completed.addAll(
            levels.whereType<int>().where((n) => n >= 1 && n <= layouts.length),
          );
        }
        final score = data['best'];
        if (score is int && score >= 0) best = score;
        sound = data['sound'] != false;
        music = data['music'] == true;
        vibration = data['vibration'] != false;
      }
    } on FormatException {
      // Invalid saves start with default progress and preferences.
    } on TypeError {
      // An incompatible stored value also falls back to defaults.
    }
  }

  static const key = 'prism_breaker_v1';
  final SharedPreferences preferences;
  final Set<int> _completed = {};
  int best = 0;
  bool sound = true;
  bool music = false;
  bool vibration = true;
  Future<void> _writes = Future.value();
  bool saveFailed = false;

  bool completed(int level) => _completed.contains(level);
  bool unlocked(int level) =>
      level >= 1 &&
      level <= layouts.length &&
      (level == 1 || completed(level) || completed(level - 1));
  int get current => List.generate(layouts.length, (i) => i + 1).firstWhere(
    (n) => unlocked(n) && !completed(n),
    orElse: () => layouts.length,
  );

  Future<void> recordScore(int score) {
    if (score <= best) return _writes;
    best = score;
    return _save();
  }

  Future<void> finish(int level, int score) {
    if (!unlocked(level)) return _writes;
    final changed = _completed.add(level) || score > best;
    best = math.max(best, score);
    return changed ? _save() : _writes;
  }

  Future<void> settings({bool? effects, bool? soundtrack, bool? haptics}) {
    sound = effects ?? sound;
    music = soundtrack ?? music;
    vibration = haptics ?? vibration;
    return _save();
  }

  Future<void> reset() {
    _completed.clear();
    best = 0;
    return _save();
  }

  Future<void> _save() {
    final json = jsonEncode({
      'completed': _completed.toList()..sort(),
      'best': best,
      'sound': sound,
      'music': music,
      'vibration': vibration,
    });
    _writes = _writes.then((_) async {
      var success = false;
      try {
        success = await preferences.setString(key, json);
      } on Exception catch (error) {
        debugPrint('Could not save Prism Breaker preferences: $error');
      }
      if (saveFailed == success) {
        saveFailed = !success;
        notifyListeners();
      }
    });
    notifyListeners();
    return _writes;
  }
}
