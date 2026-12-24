/// TWIND progression.
///
/// Safety rule: XP is awarded only for participation, exploration, mutual help
/// and safe riding — never for speeding or risky behaviour.
library;

class LevelInfo {
  const LevelInfo({
    required this.level,
    required this.inLevel,
    required this.forNext,
  });
  final int level;
  final int inLevel;
  final int forNext;
  double get progress => forNext <= 0 ? 0 : (inLevel / forNext).clamp(0.0, 1.0);
}

int _needForLevel(int level) => 250 + (level - 1) * 100;

LevelInfo levelInfo(int xp) {
  var lvl = 1;
  var remaining = xp < 0 ? 0 : xp;
  while (remaining >= _needForLevel(lvl)) {
    remaining -= _needForLevel(lvl);
    lvl++;
  }
  return LevelInfo(level: lvl, inLevel: remaining, forNext: _needForLevel(lvl));
}

int levelForXp(int xp) => levelInfo(xp).level;

/// XP rewards (documented, transparent, shown in the UI).
class Xp {
  static const int post = 15;
  static const int comment = 3;
  static const int routeCreate = 20;
  static const int meetJoin = 10;
  static const int meetCreate = 15;
  static const int tripReal = 20;
  static const int bikeAdd = 10;
  static const int maintenanceDone = 5;
  static const int clubJoin = 5;
  static const int helpCreate = 10;
  static const int helpRespond = 25;
  static const int chatMessage = 1;
}
