enum HitZone { head, body, limb }

enum GameMode { ffa, teams }

class Rules {
  const Rules._();

  static const int maxHp = 100;
  static const int maxPlayers = 8;
  static const int matchSeconds = 120;
  static const double respawnSeconds = 3.0;
  static const double spawnShieldSeconds = 2.0;

  static const double grenadeCooldown = 8.0;
  static const int grenadeDamage = 65;
  static const double flashCooldown = 10.0;
  static const double flashDuration = 2.2;

  static const double headMultiplier = 2.0;
  static const double bodyMultiplier = 1.0;
  static const double limbMultiplier = 0.7;

  static int computeDamage(int baseDamage, HitZone zone) {
    final mult = switch (zone) {
      HitZone.head => headMultiplier,
      HitZone.body => bodyMultiplier,
      HitZone.limb => limbMultiplier,
    };
    return (baseDamage * mult).round();
  }

  static int xpForLevel(int level) => 120 + (level - 1) * 80;

  static int soloCoins(int wave, int kills) => 15 + wave * 12 + kills * 4;
  static int soloXp(int wave, int kills) => 20 + wave * 18 + kills * 6;
  static int matchCoins({required bool won, required int kills}) =>
      (won ? 60 : 25) + kills * 12;
  static int matchXp({required bool won, required int kills}) =>
      (won ? 90 : 40) + kills * 18;
}
