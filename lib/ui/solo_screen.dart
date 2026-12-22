import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/ads.dart';
import '../core/profile.dart';
import '../core/review.dart';
import '../core/sensor_aim.dart';
import '../core/sfx.dart';
import '../game/rules.dart';
import '../game/solo_game.dart';
import 'camera_layer.dart';
import 'fx.dart';
import 'widgets.dart';

class SoloScreen extends StatefulWidget {
  const SoloScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<SoloScreen> createState() => _SoloScreenState();
}

class _SoloScreenState extends State<SoloScreen> with SingleTickerProviderStateMixin {
  late SoloGame _game;
  late final SensorAim _aim;
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  double _beamAlpha = 0;
  double _hitMarker = 0;
  double _recoil = 0;
  double _hurtAlpha = 0;
  double _flashAlpha = 0;
  String? _banner;
  double _bannerTimer = 0;
  bool _firing = false;
  bool _finished = false;
  bool _doubled = false;

  Profile get profile => widget.profile;

  @override
  void initState() {
    super.initState();
    _aim = SensorAim()..sensitivity = profile.aimSensitivity;
    _game = SoloGame(weapon: profile.equippedWeapon);
    WakelockPlus.enable().catchError((_) {});
    _ticker = createTicker(_onTick)..start();
    _showBanner('Look around, drones incoming!', 2.0);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _aim.dispose();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _showBanner(String text, double seconds) {
    _banner = text;
    _bannerTimer = seconds;
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    _game.aimYaw = _aim.yaw;
    _game.aimPitch = _aim.pitch;

    if (_firing && _game.weapon.auto) {
      _tryFire();
    }

    _game.tick(dt);
    for (final ev in _game.drainEvents()) {
      switch (ev.type) {
        case SoloEventType.waveStart:
          Sfx.instance.play(SfxClip.go);
          _showBanner(ev.message ?? 'WAVE ${_game.wave}', 2.0);
        case SoloEventType.hit:
          _hitMarker = 1.0;
          Sfx.instance.play(SfxClip.hit, volume: 0.7);
          if (ev.headshot) _showBanner(ev.message ?? 'CRIT!', 0.6);
        case SoloEventType.kill:
          Sfx.instance.play(SfxClip.kill);
        case SoloEventType.bossDown:
          Sfx.instance.play(SfxClip.boom);
          _showBanner('BOSS DOWN!', 1.6);
        case SoloEventType.playerHit:
          _hurtAlpha = 1.0;
          Sfx.instance.play(SfxClip.hurt);
        case SoloEventType.grenade:
          Sfx.instance.play(SfxClip.boom);
          _flashAlpha = profile.brightFlashes ? 0.55 : 0.18;
          _showBanner('BOOM!', 0.9);
        case SoloEventType.flash:
          Sfx.instance.play(SfxClip.beep);
          _flashAlpha = profile.brightFlashes ? 0.85 : 0.25;
          _showBanner('DRONES FLASHED!', 1.1);
        case SoloEventType.gameOver:
          _finish();
      }
    }

    _beamAlpha = math.max(0, _beamAlpha - dt * 7);
    _hitMarker = math.max(0, _hitMarker - dt * 4.5);
    _recoil = math.max(0, _recoil - dt * 6.5);
    _hurtAlpha = math.max(0, _hurtAlpha - dt * 2.2);
    _flashAlpha = math.max(0, _flashAlpha - dt * 1.9);
    if (_bannerTimer > 0) {
      _bannerTimer = math.max(0, _bannerTimer - dt);
      if (_bannerTimer == 0) _banner = null;
    }

    if (mounted) setState(() {});
  }

  void _tryFire() {
    if (_game.gameOver) return;
    if (_game.ammo <= 0 && !_game.isReloading) {
      Sfx.instance.play(SfxClip.empty);
      _game.reload();
      Sfx.instance.play(SfxClip.reload);
      return;
    }
    if (_game.fire()) {
      _beamAlpha = 1.0;
      _recoil = 1.0;
      Sfx.instance.play(SfxClip.shoot);
      if (_game.isReloading) {
        Sfx.instance.play(SfxClip.reload);
      }
    }
  }

  void _reload() {
    if (_game.isReloading || _game.ammo >= _game.weapon.magSize) return;
    _game.reload();
    Sfx.instance.play(SfxClip.reload);
  }

  void _grenade() {
    _game.throwGrenade();
  }

  void _flash() {
    _game.throwFlash();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    profile.recordSolo(wave: _game.wave, kills: _game.kills);
    profile.addCoins(_game.earnedCoins);
    profile.addXp(_game.earnedXp);
    AppReview.maybePrompt(profile, wave: _game.wave);
  }

  Future<void> _doubleCoins() async {
    if (_doubled) return;
    final shown = await Ads.instance.showRewarded(
      onEarned: () {
        if (!mounted) return;
        _doubled = true;
        profile.addCoins(_game.earnedCoins);
        Sfx.instance.play(SfxClip.kill);
        setState(() {});
      },
    );
    if (!shown && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rewarded video not ready yet. Try again shortly.')),
      );
    }
  }

  void _restart() {
    setState(() {
      _game = SoloGame(weapon: profile.equippedWeapon);
      _finished = false;
      _doubled = false;
      _hurtAlpha = 0;
      _flashAlpha = 0;
      _showBanner('WAVE 1', 1.6);
    });
    Sfx.instance.play(SfxClip.go);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final weapon = _game.weapon;
    const hfov = 1.15;
    final vfov = hfov * (size.height / size.width);

    Drone? lockedDrone;
    for (final d in _game.drones) {
      if (!d.alive) continue;
      final dy = SoloGame.normalizeAngle(d.yaw - _aim.yaw);
      final dp = d.pitch - _aim.pitch;
      if (math.sqrt(dy * dy + dp * dp) <= d.radius * (6.2 / d.distance).clamp(0.75, 1.5)) {
        lockedDrone = d;
        break;
      }
    }

    return Scaffold(
      backgroundColor: LLColors.bg,
      body: GestureDetector(
        onPanUpdate: (details) {
          _aim.addDelta(details.delta.dx * 0.0042, -details.delta.dy * 0.0038);
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraLayer(yaw: _aim.yaw, pitch: _aim.pitch),

            // Drones projected into screen space
            ..._buildDrones(size, hfov, vfov),

            // Off-screen drone direction indicator
            _offscreenArrow(size, hfov),

            // Laser beam tracer
            LaserBeamOverlay(alpha: _beamAlpha, color: weapon.laserColor),

            // Weapon in hand (first-person sprite)
            Positioned(
              right: -12,
              bottom: -18 - _recoil * 18,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: -_recoil * 0.06,
                  child: WeaponImage(
                    weapon: weapon,
                    skin: profile.equippedSkin,
                    firstPerson: true,
                    height: size.height * 0.36,
                  ),
                ),
              ),
            ),

            // Center reticle
            Center(
              child: IgnorePointer(
                child: Reticle(
                  color: weapon.laserColor,
                  hitMarker: _hitMarker,
                  locked: lockedDrone != null,
                ),
              ),
            ),

            // Damage & flash overlays
            DamageVignette(hurtAlpha: _hurtAlpha, flashAlpha: _flashAlpha),

            // HUD
            SafeArea(child: _hud()),

            // Center wave/event banner
            if (_banner != null && !_game.gameOver)
              Positioned(
                top: size.height * 0.17,
                left: 24,
                right: 24,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0A122E),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: LLColors.cyan.withValues(alpha: 0.7)),
                      ),
                      child: Text(
                        _banner!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            if (_game.gameOver) _gameOverOverlay(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildDrones(Size size, double hfov, double vfov) {
    final sorted = _game.drones.where((d) => d.alive).toList()
      ..sort((a, b) => b.distance.compareTo(a.distance));

    final widgets = <Widget>[];
    for (final d in sorted) {
      final dy = SoloGame.normalizeAngle(d.yaw - _aim.yaw);
      final dp = d.pitch - _aim.pitch;
      if (dy.abs() > hfov * 0.75 || dp.abs() > vfov * 0.75) continue;

      final sx = size.width * (0.5 + dy / hfov);
      final sy = size.height * (0.5 - dp / vfov);
      final baseSize = switch (d.kind) {
        DroneKind.scout => 86.0,
        DroneKind.striker => 98.0,
        DroneKind.tank => 116.0,
        DroneKind.boss => 176.0,
      };
      final px = baseSize * (6.2 / d.distance).clamp(0.55, 1.45);
      final bob = math.sin(d.bobPhase) * 6;

      widgets.add(
        Positioned(
          left: sx - px / 2,
          top: sy - px / 2 + bob,
          width: px,
          child: IgnorePointer(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // HP bar
                Container(
                  width: px * 0.72,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (d.hp / d.maxHp).clamp(0.0, 1.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: d.kind == DroneKind.boss ? LLColors.gold : LLColors.pink,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Opacity(
                  opacity: d.stunTimer > 0 ? 0.65 : 1.0,
                  child: ColorFiltered(
                    colorFilter: d.hitFlash > 0.1
                        ? ColorFilter.mode(
                            Colors.white.withValues(alpha: d.hitFlash * 0.75),
                            BlendMode.srcATop,
                          )
                        : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                    child: Image.asset(d.asset, width: px, fit: BoxFit.contain),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  Widget _offscreenArrow(Size size, double hfov) {
    Drone? nearest;
    var bestAbs = double.infinity;
    var bestDy = 0.0;
    for (final d in _game.drones) {
      if (!d.alive) continue;
      final dy = SoloGame.normalizeAngle(d.yaw - _aim.yaw);
      if (dy.abs() < bestAbs) {
        bestAbs = dy.abs();
        bestDy = dy;
        nearest = d;
      }
    }
    if (nearest == null || bestAbs <= hfov * 0.5) return const SizedBox.shrink();

    final isRight = bestDy > 0;
    return Positioned(
      top: size.height * 0.45,
      left: isRight ? null : 14,
      right: isRight ? 14 : null,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: LLColors.pink.withValues(alpha: 0.75),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isRight ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
            color: Colors.white,
            size: 28,
          ),
        ),
      ),
    );
  }

  Widget _hud() {
    return Stack(
      children: [
        // Top HUD bar
        Positioned(
          top: 8,
          left: 12,
          right: 12,
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                style: IconButton.styleFrom(backgroundColor: const Color(0xAA0A122E)),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xCC0A122E),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: LLColors.cyan.withValues(alpha: 0.5)),
                ),
                child: Text(
                  'WAVE ${_game.wave}',
                  style: const TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xCC0A122E),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: LLColors.gold.withValues(alpha: 0.5)),
                ),
                child: Text(
                  '${_game.kills} KILLS • ${_game.score}',
                  style: const TextStyle(color: LLColors.gold, fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ),
            ],
          ),
        ),

        // Bottom left: HP, ammo, gadgets
        Positioned(
          left: 16,
          bottom: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _gadgetBtn(
                    asset: 'assets/ui/grenade.png',
                    cooldown: _game.grenadeCd,
                    onTap: _grenade,
                  ),
                  const SizedBox(width: 10),
                  _gadgetBtn(
                    asset: 'assets/ui/flash.png',
                    cooldown: _game.flashCd,
                    onTap: _flash,
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _reload,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xCC0A122E),
                        shape: BoxShape.circle,
                        border: Border.all(color: LLColors.cyan.withValues(alpha: 0.6)),
                      ),
                      child: const Icon(Icons.refresh_rounded, color: LLColors.cyan, size: 24),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 145,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _game.hp / Rules.maxHp,
                    minHeight: 10,
                    backgroundColor: Colors.black54,
                    color: _game.hp > 35 ? LLColors.green : LLColors.danger,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _game.isReloading
                    ? 'RELOADING...'
                    : 'HP ${_game.hp}  •  ${_game.ammo}/${_game.weapon.magSize}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13),
              ),
            ],
          ),
        ),

        // Bottom right: Fire trigger
        Positioned(
          right: 20,
          bottom: 24,
          child: Listener(
            onPointerDown: (_) {
              _firing = true;
              _tryFire();
            },
            onPointerUp: (_) => _firing = false,
            onPointerCancel: (_) => _firing = false,
            child: Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [LLColors.pink, LLColors.pink.withValues(alpha: 0.45)],
                ),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(color: LLColors.pink.withValues(alpha: 0.5), blurRadius: 22),
                ],
              ),
              child: const Icon(Icons.gps_fixed_rounded, color: Colors.white, size: 38),
            ),
          ),
        ),
      ],
    );
  }

  Widget _gadgetBtn({required String asset, required double cooldown, required VoidCallback onTap}) {
    final ready = cooldown <= 0;
    return GestureDetector(
      onTap: ready ? onTap : null,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: const Color(0xCC0A122E),
          shape: BoxShape.circle,
          border: Border.all(color: ready ? LLColors.gold : Colors.white24, width: 1.5),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: ready ? 1 : 0.35, child: Image.asset(asset, width: 28, height: 28)),
            if (!ready)
              Text(
                cooldown.ceil().toString(),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
              ),
          ],
        ),
      ),
    );
  }

  Widget _gameOverOverlay() {
    return ColoredBox(
      color: const Color(0xCC05081A),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LLColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: LLColors.pink, width: 1.8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'MATCH OVER',
                style: TextStyle(color: LLColors.pink, fontWeight: FontWeight.w900, fontSize: 26, letterSpacing: 1.5),
              ),
              const SizedBox(height: 12),
              Text(
                'WAVE ${_game.wave}  •  ${_game.kills} KILLS  •  ${_game.score} PTS',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/ui/coin.png', width: 26, height: 26),
                  const SizedBox(width: 8),
                  Text(
                    '+${_doubled ? _game.earnedCoins * 2 : _game.earnedCoins} COINS',
                    style: const TextStyle(color: LLColors.gold, fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '+${_game.earnedXp} XP',
                style: const TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 18),
              if (!_doubled)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: NeonButton(
                    label: 'WATCH AD: 2X COINS',
                    icon: Icons.play_circle_outline_rounded,
                    color: LLColors.gold,
                    height: 48,
                    onPressed: _doubleCoins,
                  ),
                ),
              NeonButton(
                label: 'REMATCH',
                icon: Icons.replay_rounded,
                color: LLColors.cyan,
                height: 48,
                onPressed: _restart,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('BACK TO LOBBY', style: TextStyle(color: LLColors.muted, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
