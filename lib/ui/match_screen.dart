import 'dart:async';

import 'package:flutter/material.dart';

import '../core/aim.dart';
import '../core/profile.dart';
import '../core/sfx.dart';
import '../game/rules.dart';
import '../net/session.dart';
import 'camera_layer.dart';
import 'fx.dart';
import 'widgets.dart';

class MatchScreen extends StatefulWidget {
  const MatchScreen({
    super.key,
    required this.profile,
    required this.session,
  });

  final Profile profile;
  final MatchSession session;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  final _tracker = const AimTracker();
  StreamSubscription<NetEvent>? _evSub;
  late int _ammo;
  double _beamAlpha = 0;
  double _flashAlpha = 0;
  double _hurtAlpha = 0;
  String? _banner;
  bool _rewarded = false;

  MatchSession get session => widget.session;
  Profile get profile => widget.profile;

  @override
  void initState() {
    super.initState();
    _ammo = profile.equippedWeapon.magSize;
    session.addListener(_onState);
    _evSub = session.events.listen(_onEvent);
  }

  @override
  void dispose() {
    session.removeListener(_onState);
    _evSub?.cancel();
    super.dispose();
  }

  void _onState() {
    if (!mounted) return;
    if (!session.snapshot.inMatch && !_rewarded && session.snapshot.winnerName != null) {
      _rewarded = true;
      final me = session.snapshot.players.where((p) => p.id == session.selfId).firstOrNull;
      final won = session.snapshot.winnerName == profile.playerName;
      final kills = me?.kills ?? 0;
      profile.recordMatch(won: won, kills: kills);
      profile.addCoins(Rules.matchCoins(won: won, kills: kills));
      profile.addXp(Rules.matchXp(won: won, kills: kills));
    }
    setState(() {});
  }

  void _onEvent(NetEvent ev) {
    if (!mounted) return;
    switch (ev.kind) {
      case 'flash':
        if (ev.attackerId != session.selfId) {
          setState(() {
            _flashAlpha = profile.brightFlashes ? 0.9 : 0.3;
            _banner = ev.message;
          });
          Sfx.instance.play(SfxClip.beep);
        }
      case 'hit':
        if (ev.targetId == session.selfId) {
          setState(() => _hurtAlpha = 0.8);
          Sfx.instance.play(SfxClip.hurt);
        } else if (ev.attackerId == session.selfId) {
          Sfx.instance.play(SfxClip.hit);
        }
      case 'kill':
        Sfx.instance.play(SfxClip.kill);
        setState(() => _banner = ev.message);
      case 'end':
        setState(() => _banner = ev.message);
    }
  }

  void _fire() {
    if (_ammo <= 0) {
      Sfx.instance.play(SfxClip.empty);
      _reload();
      return;
    }
    setState(() {
      _ammo -= 1;
      _beamAlpha = 1.0;
    });
    Sfx.instance.play(SfxClip.shoot);

    final opps = session.snapshot.players
        .where((p) => p.id != session.selfId && p.alive)
        .toList();
    if (opps.isNotEmpty) {
      final targets = [
        for (var i = 0; i < opps.length; i++)
          AimTarget(
            id: opps[i].id,
            name: opps[i].name,
            rect: Rect.fromCenter(
              center: Offset(0.5, 0.5),
              width: 0.24,
              height: 0.38,
            ),
          ),
      ];
      final hit = _tracker.resolve(targets, const Offset(0.5, 0.5));
      if (hit != null) {
        session.sendHit(
          targetId: hit.target.id,
          baseDamage: profile.equippedWeapon.damage,
          zone: hit.zone,
        );
      }
    }

    Future<void>.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _beamAlpha = 0);
    });
  }

  void _reload() {
    Sfx.instance.play(SfxClip.reload);
    setState(() => _ammo = profile.equippedWeapon.magSize);
  }

  void _leave() {
    session.leave();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final snap = session.snapshot;
    final weapon = profile.equippedWeapon;
    final me = snap.players.where((p) => p.id == session.selfId).firstOrNull;
    final opps = snap.players.where((p) => p.id != session.selfId).toList();

    return Scaffold(
      backgroundColor: LLColors.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CameraLayer(),
          LaserBeamOverlay(alpha: _beamAlpha, color: weapon.laserColor),
          DamageVignette(hurtAlpha: _hurtAlpha, flashAlpha: _flashAlpha),
          Positioned(
            right: -10,
            bottom: -16,
            child: IgnorePointer(
              child: WeaponImage(
                weapon: weapon,
                skin: profile.equippedSkin,
                firstPerson: true,
                height: MediaQuery.sizeOf(context).height * 0.34,
              ),
            ),
          ),
          Center(child: Reticle(color: weapon.laserColor)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: _leave,
                        style: IconButton.styleFrom(backgroundColor: const Color(0xAA0A122E)),
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xCC0A122E),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          '${snap.secondsLeft}s  •  ${snap.code}',
                          style: const TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w900),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xCC0A122E),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          'K ${me?.kills ?? 0} / D ${me?.deaths ?? 0}',
                          style: const TextStyle(color: LLColors.gold, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  if (_banner != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0A122E),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: LLColors.pink),
                      ),
                      child: Text(
                        _banner!,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                  if (opps.isEmpty)
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Waiting for rivals on same Wi-Fi...',
                          style: TextStyle(color: LLColors.muted, fontWeight: FontWeight.w700),
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => session.sendFlash(),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: const Color(0xCC0A122E),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: LLColors.gold),
                                  ),
                                  child: Image.asset('assets/ui/flash.png', width: 26, height: 26),
                                ),
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: _reload,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: const Color(0xCC0A122E),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: LLColors.cyan),
                                  ),
                                  child: const Icon(Icons.refresh_rounded, color: LLColors.cyan),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'HP ${me?.hp ?? 100}  •  $_ammo/${weapon.magSize}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: _fire,
                        child: Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: LLColors.pink,
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                          child: const Icon(Icons.gps_fixed_rounded, color: Colors.white, size: 36),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (!snap.inMatch) _results(snap),
        ],
      ),
    );
  }

  Widget _results(RoomSnapshot snap) {
    final sorted = [...snap.players]..sort((a, b) => b.kills.compareTo(a.kills));
    return ColoredBox(
      color: const Color(0xD805081A),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 26),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: LLColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: LLColors.gold, width: 1.6),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                snap.winnerName == profile.playerName ? 'YOU WIN!' : 'MATCH OVER',
                style: const TextStyle(color: LLColors.gold, fontWeight: FontWeight.w900, fontSize: 24),
              ),
              const SizedBox(height: 12),
              ...sorted.map(
                (p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Text(p.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      Text('${p.kills} K / ${p.deaths} D', style: const TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (session.isHost)
                NeonButton(
                  label: 'REMATCH',
                  color: LLColors.cyan,
                  onPressed: () {
                    _rewarded = false;
                    session.startMatch();
                  },
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _leave,
                child: const Text('BACK TO LOBBY', style: TextStyle(color: LLColors.muted, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
