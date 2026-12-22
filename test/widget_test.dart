import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laserloft/core/aim.dart';
import 'package:laserloft/core/body_hit.dart';
import 'package:laserloft/core/profile.dart';
import 'package:laserloft/core/room_code.dart';
import 'package:laserloft/core/store.dart';
import 'package:laserloft/game/rules.dart';
import 'package:laserloft/game/solo_game.dart';
import 'package:laserloft/game/weapons.dart';
import 'package:laserloft/main.dart';
import 'package:laserloft/ui/lobby_screen.dart';

void main() {
  test('All 6 original weapons are registered with asset paths', () {
    final ids = kWeapons.map((w) => w.id).toList();
    expect(ids, ['cakmak', 'ari', 'sacma', 'poyraz', 'gurz', 'kartal']);
    for (final w in kWeapons) {
      expect(w.fpAsset, 'assets/weapons/${w.id}_fp.png');
      expect(w.iconAsset, 'assets/weapons/${w.id}_icon.png');
    }
  });

  test('Hit zone damage multipliers follow Laserloft rules', () {
    expect(Rules.computeDamage(20, HitZone.head), 40);
    expect(Rules.computeDamage(20, HitZone.body), 20);
    expect(Rules.computeDamage(20, HitZone.limb), 14);
    expect(applyHit(baseDamage: 20, zone: HitZone.head, currentHp: 35).eliminated, isTrue);
    expect(applyHit(baseDamage: 20, zone: HitZone.head, currentHp: 35, shielded: true).damage, 0);
  });

  test('RoomCode generates and validates 4-letter codes', () {
    final code = RoomCode.generate(math.Random(7));
    expect(RoomCode.isValid(code), isTrue);
    expect(RoomCode.validate('ab'), isNotNull);
    expect(RoomCode.validate('wxyz'), isNull);
  });

  test('AimTracker resolves head, body, and limb hit zones', () {
    const tracker = AimTracker();
    const target = AimTarget(
      id: 'p1',
      name: 'RIVAL',
      rect: Rect.fromLTWH(0.4, 0.2, 0.2, 0.6),
    );
    expect(tracker.resolve([target], const Offset(0.5, 0.25))?.zone, HitZone.head);
    expect(tracker.resolve([target], const Offset(0.5, 0.50))?.zone, HitZone.body);
    expect(tracker.resolve([target], const Offset(0.5, 0.75))?.zone, HitZone.limb);
    expect(tracker.resolve([target], const Offset(0.1, 0.50)), isNull);
  });

  test('SoloGame spawns drones, hits targets, and triggers grenade/flash', () {
    final game = SoloGame(weapon: weaponById('kartal'), seed: 42);
    expect(game.drones, isNotEmpty);

    final d = game.drones.first;
    game.aimYaw = d.yaw;
    game.aimPitch = d.pitch;
    expect(game.fire(), isTrue);
    expect(d.hp, lessThan(d.maxHp));

    final survivor = game.drones.firstWhere((drone) => drone.alive);
    expect(game.throwFlash(), isTrue);
    expect(survivor.stunTimer, greaterThan(0));
    expect(game.canFlash, isFalse);

    expect(game.throwGrenade(), isTrue);
    expect(game.canGrenade, isFalse);
  });

  test('Store crate opening and profile leveling work', () {
    final profile = Profile(coins: 100, crates: 1);
    final reward = Store.openCrate(profile, math.Random(1));
    expect(reward, isNotNull);
    expect(profile.crates, 0);
    expect(profile.coins, greaterThan(100));

    final gained = profile.addXp(Rules.xpForLevel(1));
    expect(gained, 1);
    expect(profile.level, 2);
    expect(profile.crates, 1);

    // 3 rewarded ads required to unlock locked items.
    expect(profile.recordRewardedAdFor('weapon_ari'), isFalse);
    expect(profile.adsWatchedFor('weapon_ari'), 1);
    expect(profile.recordRewardedAdFor('weapon_ari'), isFalse);
    expect(profile.adsWatchedFor('weapon_ari'), 2);
    expect(profile.recordRewardedAdFor('weapon_ari'), isTrue);
  });

  testWidgets('LaserloftApp renders lobby screen with key actions', (tester) async {
    final profile = Profile();
    await tester.pumpWidget(
      MaterialApp(home: LobbyScreen(profile: profile)),
    );
    await tester.pump();
    expect(find.text('SOLO: DRONE HUNT'), findsOneWidget);
    expect(find.text('PLAY SOLO'), findsOneWidget);
    expect(find.text('HOST'), findsOneWidget);
    expect(find.text('ARMORY'), findsOneWidget);
    expect(find.text('SHOP'), findsOneWidget);
    expect(find.text('ARENA'), findsWidgets);
    expect(find.text('AR LASER TAG'), findsOneWidget);

    // Ensure SplashScreen mounts cleanly with Arena logo.
    await tester.pumpWidget(LaserloftApp(profile: profile));
    await tester.pump(const Duration(seconds: 2));
  });
}
