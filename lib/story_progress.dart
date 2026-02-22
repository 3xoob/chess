import 'package:shared_preferences/shared_preferences.dart';

class StoryProgress {
  static const _prefix = 'story_completed_';

  Future<bool> isCompleted(String id) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_prefix$id') ?? false;
  }

  Future<void> complete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_prefix$id', true);
  }
}
