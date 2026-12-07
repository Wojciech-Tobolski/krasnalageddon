import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class Session {
  const Session({required this.playerId, this.majorId});

  /// Anonymous player id generated on the device (FR4.1).
  final String playerId;
  final int? majorId;

  bool get hasJoined => majorId != null;

  /// Shortened id shown on the onboarding screen, e.g. "3f9a…c21e".
  String get shortPlayerId => '${playerId.substring(0, 4)}…${playerId.substring(playerId.length - 4)}';
}

abstract interface class SessionStore {
  Future<Session> load();
  Future<void> saveMajor(int majorId);
}

class PreferencesSessionStore implements SessionStore {
  PreferencesSessionStore(this._prefs);

  static const _playerIdKey = 'player_id';
  static const _majorIdKey = 'major_id';
  static const keys = {_playerIdKey, _majorIdKey};

  final SharedPreferencesWithCache _prefs;

  static Future<PreferencesSessionStore> open() async => PreferencesSessionStore(
    await SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions(allowList: keys)),
  );

  @override
  Future<Session> load() async {
    var playerId = _prefs.getString(_playerIdKey);
    if (playerId == null) {
      playerId = const Uuid().v4();
      await _prefs.setString(_playerIdKey, playerId);
    }
    return Session(playerId: playerId, majorId: _prefs.getInt(_majorIdKey));
  }

  @override
  Future<void> saveMajor(int majorId) => _prefs.setInt(_majorIdKey, majorId);
}
