import 'package:shared_preferences/shared_preferences.dart';

class StatsService {
  StatsService._();
  static final StatsService instance = StatsService._();

  SharedPreferences? _prefs;
  static const _winsKey = 'checkers_wins';
  static const _lossesKey = 'checkers_losses';

  Future<void> _ensureLoaded() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<(int wins, int losses)> getStats() async {
    await _ensureLoaded();
    return (_prefs!.getInt(_winsKey) ?? 0, _prefs!.getInt(_lossesKey) ?? 0);
  }

  Future<void> recordWin() => _increment(_winsKey);
  Future<void> recordLoss() => _increment(_lossesKey);

  Future<void> _increment(String key) async {
    await _ensureLoaded();
    await _prefs!.setInt(key, (_prefs!.getInt(key) ?? 0) + 1);
  }
}
