import 'dart:math' as math;

import 'rules.dart';
import 'weapons.dart';

enum DroneKind { scout, striker, tank, boss }

enum SoloEventType { waveStart, hit, kill, bossDown, playerHit, grenade, flash, gameOver }

class SoloEvent {
  const SoloEvent({
    required this.type,
    this.message,
    this.damage = 0,
    this.headshot = false,
    this.x = 0.5,
    this.y = 0.5,
    this.droneId,
  });

  final SoloEventType type;
  final String? message;
  final int damage;
  final bool headshot;
  final double x;
  final double y;
  final int? droneId;
}

class Drone {
  Drone({
    required this.id,
    required this.kind,
    required this.yaw,
    required this.pitch,
    required this.distance,
    required this.maxHp,
    required this.speed,
    required this.fireInterval,
    required this.droneDamage,
    required this.radius,
  }) : hp = maxHp,
       fireTimer = 1.4 + fireInterval * 0.5,
       baseYawSpeed = (id.isEven ? 1 : -1) * speed;

  final int id;
  final DroneKind kind;
  double yaw; // radians, -pi..pi
  double pitch; // radians, -0.45..0.55
  double distance; // meters, 3.0..12.0
  final int maxHp;
  int hp;
  final double speed;
  final double baseYawSpeed;
  final double fireInterval;
  final int droneDamage;
  final double radius; // angular hitbox factor

  double fireTimer;
  double hitFlash = 0;
  double stunTimer = 0;
  double bobPhase = 0;

  bool get alive => hp > 0;

  String get asset => switch (kind) {
    DroneKind.scout => 'assets/ui/drone_scout.png',
    DroneKind.striker => 'assets/ui/drone_striker.png',
    DroneKind.tank => 'assets/ui/drone_tank.png',
    DroneKind.boss => 'assets/ui/drone_boss.png',
  };

  String get label => switch (kind) {
    DroneKind.scout => 'SCOUT',
    DroneKind.striker => 'STRIKER',
    DroneKind.tank => 'TANK',
    DroneKind.boss => 'BOSS',
  };
}

class SoloGame {
  SoloGame({required this.weapon, int? seed})
    : _rng = math.Random(seed),
      ammo = weapon.magSize {
    _spawnWave(1);
  }

  final math.Random _rng;
  final Weapon weapon;

  final List<Drone> drones = [];
  final List<SoloEvent> _events = [];

  int wave = 1;
  int hp = Rules.maxHp;
  int kills = 0;
  int headshots = 0;
  int score = 0;
  int ammo;
  double reloadTimer = 0;
  double fireCooldown = 0;
  double grenadeCd = 0;
  double flashCd = 0;
  double time = 0;
  double _waveClearTimer = 0;
  bool gameOver = false;

  // Player aim in radians
  double aimYaw = 0;
  double aimPitch = 0;

  bool get isReloading => reloadTimer > 0;
  bool get canGrenade => !gameOver && grenadeCd <= 0;
  bool get canFlash => !gameOver && flashCd <= 0;

  List<SoloEvent> drainEvents() {
    if (_events.isEmpty) return const [];
    final copy = List<SoloEvent>.from(_events);
    _events.clear();
    return copy;
  }

  int get earnedCoins => Rules.soloCoins(wave, kills);
  int get earnedXp => Rules.soloXp(wave, kills);

  static double normalizeAngle(double angle) {
    var a = angle;
    while (a > math.pi) {
      a -= math.pi * 2;
    }
    while (a < -math.pi) {
      a += math.pi * 2;
    }
    return a;
  }

  void _spawnWave(int w) {
    wave = w;
    drones.clear();
    _waveClearTimer = 0;

    final isBossWave = w % 3 == 0;
    final count = math.min(9, 3 + w);
    var nextId = w * 100;

    if (isBossWave) {
      drones.add(
        Drone(
          id: nextId++,
          kind: DroneKind.boss,
          yaw: normalizeAngle(aimYaw + (_rng.nextDouble() - 0.5) * 1.4),
          pitch: 0.08,
          distance: 7.5,
          maxHp: 220 + w * 45,
          speed: 0.24,
          fireInterval: 2.2,
          droneDamage: 16,
          radius: 0.20,
        ),
      );
    }

    final escortCount = isBossWave ? math.max(2, count - 2) : count;
    for (var i = 0; i < escortCount; i++) {
      final kind = _pickKind(w, i);
      final yaw = normalizeAngle(
        aimYaw + (i / escortCount) * math.pi * 2 - math.pi + (_rng.nextDouble() - 0.5) * 0.4,
      );
      final pitch = (_rng.nextDouble() - 0.4) * 0.45;
      final dist = switch (kind) {
        DroneKind.scout => 5.5 + _rng.nextDouble() * 3.0,
        DroneKind.striker => 6.0 + _rng.nextDouble() * 3.0,
        DroneKind.tank => 4.8 + _rng.nextDouble() * 2.4,
        DroneKind.boss => 7.5,
      };
      final maxHp = switch (kind) {
        DroneKind.scout => 42 + w * 6,
        DroneKind.striker => 64 + w * 10,
        DroneKind.tank => 115 + w * 16,
        DroneKind.boss => 220 + w * 45,
      };
      final speed = switch (kind) {
        DroneKind.scout => 0.48 + w * 0.02,
        DroneKind.striker => 0.34 + w * 0.015,
        DroneKind.tank => 0.18 + w * 0.01,
        DroneKind.boss => 0.24,
      };
      final interval = switch (kind) {
        DroneKind.scout => 3.4,
        DroneKind.striker => 2.5,
        DroneKind.tank => 3.2,
        DroneKind.boss => 2.2,
      };
      final dmg = switch (kind) {
        DroneKind.scout => 6,
        DroneKind.striker => 10,
        DroneKind.tank => 14,
        DroneKind.boss => 16,
      };
      final radius = switch (kind) {
        DroneKind.scout => 0.115,
        DroneKind.striker => 0.125,
        DroneKind.tank => 0.145,
        DroneKind.boss => 0.20,
      };
      drones.add(
        Drone(
          id: nextId++,
          kind: kind,
          yaw: yaw,
          pitch: pitch,
          distance: dist,
          maxHp: maxHp,
          speed: speed,
          fireInterval: interval,
          droneDamage: dmg,
          radius: radius,
        )..bobPhase = _rng.nextDouble() * math.pi * 2,
      );
    }

    _events.add(
      SoloEvent(
        type: SoloEventType.waveStart,
        message: isBossWave ? 'WAVE $w — BOSS INCOMING!' : 'WAVE $w',
      ),
    );
  }

  DroneKind _pickKind(int w, int index) {
    if (w == 1) return DroneKind.scout;
    if (w == 2) return index.isEven ? DroneKind.scout : DroneKind.striker;
    final r = _rng.nextDouble();
    if (r < 0.40) return DroneKind.scout;
    if (r < 0.78) return DroneKind.striker;
    return DroneKind.tank;
  }

  void tick(double dt) {
    if (gameOver) return;
    final step = dt.clamp(0.0, 0.05);
    time += step;

    if (fireCooldown > 0) fireCooldown = math.max(0, fireCooldown - step);
    if (grenadeCd > 0) grenadeCd = math.max(0, grenadeCd - step);
    if (flashCd > 0) flashCd = math.max(0, flashCd - step);

    if (reloadTimer > 0) {
      reloadTimer = math.max(0, reloadTimer - step);
      if (reloadTimer == 0) {
        ammo = weapon.magSize;
      }
    }

    var anyAlive = false;
    for (final d in drones) {
      if (!d.alive) continue;
      anyAlive = true;
      if (d.hitFlash > 0) d.hitFlash = math.max(0, d.hitFlash - step * 5);
      if (d.stunTimer > 0) {
        d.stunTimer = math.max(0, d.stunTimer - step);
        continue;
      }

      d.bobPhase += step * 2.2;
      d.yaw = normalizeAngle(d.yaw + d.baseYawSpeed * step);
      d.pitch = (d.pitch + math.sin(d.bobPhase) * 0.045 * step).clamp(-0.35, 0.45);

      d.fireTimer -= step;
      if (d.fireTimer <= 0) {
        d.fireTimer = d.fireInterval * (0.85 + _rng.nextDouble() * 0.35);
        hp = math.max(0, hp - d.droneDamage);
        _events.add(
          SoloEvent(
            type: SoloEventType.playerHit,
            damage: d.droneDamage,
            droneId: d.id,
          ),
        );
        if (hp <= 0) {
          gameOver = true;
          _events.add(const SoloEvent(type: SoloEventType.gameOver, message: 'DOWN!'));
          return;
        }
      }
    }

    if (!anyAlive) {
      _waveClearTimer += step;
      if (_waveClearTimer >= 1.15) {
        // Small wave-clear heal bonus.
        hp = math.min(Rules.maxHp, hp + 15);
        _spawnWave(wave + 1);
      }
    }
  }

  /// Attempts to fire the equipped weapon at the current reticle position.
  /// Returns true if a shot was actually fired.
  bool fire() {
    if (gameOver || isReloading || fireCooldown > 0) return false;
    if (ammo <= 0) {
      reload();
      return false;
    }

    ammo -= 1;
    fireCooldown = weapon.shotInterval;
    if (ammo == 0) {
      reloadTimer = weapon.reloadSeconds;
    }

    for (var p = 0; p < weapon.pellets; p++) {
      final spreadRad = weapon.spread * math.pi / 180.0;
      final sy = aimYaw + (_rng.nextDouble() - 0.5) * spreadRad * 1.4;
      final sp = aimPitch + (_rng.nextDouble() - 0.5) * spreadRad * 1.4;
      _traceShot(sy, sp);
    }
    return true;
  }

  void _traceShot(double shotYaw, double shotPitch) {
    Drone? best;
    var bestDist = double.infinity;
    var headshot = false;

    for (final d in drones) {
      if (!d.alive) continue;
      final dy = normalizeAngle(d.yaw - shotYaw);
      final dp = d.pitch - shotPitch;
      final angRadius = d.radius * (6.2 / d.distance).clamp(0.75, 1.5);
      final angularDist = math.sqrt(dy * dy + dp * dp);
      if (angularDist <= angRadius && d.distance < bestDist) {
        best = d;
        bestDist = d.distance;
        // Upper core counts as headshot/critical hit.
        headshot = angularDist <= angRadius * 0.42;
      }
    }

    if (best == null) return;
    final dmg = Rules.computeDamage(
      weapon.damage,
      headshot ? HitZone.head : HitZone.body,
    );
    _applyDamage(best, dmg, headshot: headshot);
  }

  void _applyDamage(Drone d, int dmg, {required bool headshot}) {
    if (!d.alive) return;
    d.hp = math.max(0, d.hp - dmg);
    d.hitFlash = 1.0;
    if (headshot) headshots++;

    _events.add(
      SoloEvent(
        type: SoloEventType.hit,
        damage: dmg,
        headshot: headshot,
        droneId: d.id,
        message: headshot ? 'CRIT $dmg!' : '$dmg',
      ),
    );

    if (d.hp == 0) {
      kills++;
      final pts = switch (d.kind) {
        DroneKind.scout => 100,
        DroneKind.striker => 150,
        DroneKind.tank => 250,
        DroneKind.boss => 600,
      };
      score += pts + (headshot ? 50 : 0);
      _events.add(
        SoloEvent(
          type: d.kind == DroneKind.boss ? SoloEventType.bossDown : SoloEventType.kill,
          droneId: d.id,
          message: d.kind == DroneKind.boss ? 'BOSS DOWN!' : '+$pts',
        ),
      );
    }
  }

  void reload() {
    if (gameOver || isReloading || ammo >= weapon.magSize) return;
    reloadTimer = weapon.reloadSeconds;
  }

  bool throwGrenade() {
    if (!canGrenade) return false;
    grenadeCd = Rules.grenadeCooldown;
    _events.add(const SoloEvent(type: SoloEventType.grenade, message: 'BOOM!'));

    // Damage all drones within a wide forward cone.
    for (final d in drones) {
      if (!d.alive) continue;
      final dy = normalizeAngle(d.yaw - aimYaw).abs();
      if (dy <= 0.85) {
        _applyDamage(d, Rules.grenadeDamage, headshot: false);
      }
    }
    return true;
  }

  bool throwFlash() {
    if (!canFlash) return false;
    flashCd = Rules.flashCooldown;
    _events.add(const SoloEvent(type: SoloEventType.flash, message: 'FLASHED!'));
    for (final d in drones) {
      if (!d.alive) continue;
      d.stunTimer = 3.2;
    }
    return true;
  }
}
