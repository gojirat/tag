import '../game/rules.dart';

class HitResult {
  const HitResult({
    required this.zone,
    required this.damage,
    required this.eliminated,
  });

  final HitZone zone;
  final int damage;
  final bool eliminated;
}

/// Applies weapon damage rules to a player/target hit zone.
HitResult applyHit({
  required int baseDamage,
  required HitZone zone,
  required int currentHp,
  bool shielded = false,
}) {
  if (shielded) {
    return const HitResult(zone: HitZone.body, damage: 0, eliminated: false);
  }
  final dmg = Rules.computeDamage(baseDamage, zone);
  final nextHp = currentHp - dmg;
  return HitResult(zone: zone, damage: dmg, eliminated: nextHp <= 0);
}
