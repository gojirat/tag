import 'dart:ui';

import '../game/rules.dart';

class AimTarget {
  const AimTarget({
    required this.id,
    required this.name,
    required this.rect,
    this.isEnemy = true,
  });

  final String id;
  final String name;
  final Rect rect;
  final bool isEnemy;
}

class AimResult {
  const AimResult({required this.target, required this.zone});

  final AimTarget target;
  final HitZone zone;
}

class AimTracker {
  const AimTracker();

  /// Resolves which target (if any) sits beneath the normalized reticle point.
  AimResult? resolve(List<AimTarget> targets, Offset reticle) {
    AimTarget? best;
    var bestDist = double.infinity;

    for (final t in targets) {
      if (!t.isEnemy) continue;
      if (t.rect.contains(reticle)) {
        final d = (t.rect.center - reticle).distance;
        if (d < bestDist) {
          best = t;
          bestDist = d;
        }
      }
    }

    if (best == null) return null;
    final relY = ((reticle.dy - best.rect.top) / best.rect.height).clamp(0.0, 1.0);
    final zone = switch (relY) {
      < 0.28 => HitZone.head,
      < 0.72 => HitZone.body,
      _ => HitZone.limb,
    };
    return AimResult(target: best, zone: zone);
  }
}
