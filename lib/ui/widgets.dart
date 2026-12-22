import 'package:flutter/material.dart';

import '../core/profile.dart';
import '../core/review.dart';
import '../game/weapons.dart';

class LLColors {
  const LLColors._();

  static const Color bg = Color(0xFF070B1E);
  static const Color surface = Color(0xFF10183A);
  static const Color surfaceAlt = Color(0xFF17224E);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color pink = Color(0xFFFF2A85);
  static const Color gold = Color(0xFFFFD54F);
  static const Color green = Color(0xFF00E676);
  static const Color danger = Color(0xFFFF4060);
  static const Color muted = Color(0xFF9FB0D9);
}

/// Custom neon 3D arcade logo for **Arena AR Laser Tag**.
class ArenaLogo extends StatelessWidget {
  const ArenaLogo({super.key, this.scale = 1.0});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Stack(
                children: [
                  // 3D hot-pink extrusion
                  Transform.translate(
                    offset: const Offset(3, 4),
                    child: const Text(
                      'ARENA',
                      style: TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 3,
                        height: 0.95,
                        color: LLColors.pink,
                        shadows: [
                          Shadow(color: LLColors.pink, blurRadius: 16),
                        ],
                      ),
                    ),
                  ),
                  // Glowing cyan/white gradient face
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Colors.white, Color(0xFFB3F7FF), LLColors.cyan],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ).createShader(bounds),
                    child: const Text(
                      'ARENA',
                      style: TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 3,
                        height: 0.95,
                        color: Colors.white,
                        shadows: [
                          Shadow(color: LLColors.cyan, blurRadius: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: LLColors.pink, width: 3),
                  boxShadow: [
                    BoxShadow(color: LLColors.pink.withValues(alpha: 0.7), blurRadius: 14),
                    BoxShadow(color: LLColors.cyan.withValues(alpha: 0.45), blurRadius: 22),
                  ],
                ),
                child: const Icon(Icons.gps_fixed_rounded, color: LLColors.cyan, size: 28),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Transform(
            transform: Matrix4.skewX(-0.2),
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF1A75), Color(0xFFE1007A)],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: LLColors.cyan.withValues(alpha: 0.8), width: 1.4),
                boxShadow: [
                  BoxShadow(color: LLColors.pink.withValues(alpha: 0.6), blurRadius: 14),
                  BoxShadow(color: LLColors.cyan.withValues(alpha: 0.35), blurRadius: 20),
                ],
              ),
              child: const Text(
                'AR LASER TAG',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                  letterSpacing: 3.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CoinChip extends StatelessWidget {
  const CoinChip({super.key, required this.coins, this.onTap});

  final int coins;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xCC0C1330),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: LLColors.gold.withValues(alpha: 0.65), width: 1.4),
          boxShadow: [
            BoxShadow(color: LLColors.gold.withValues(alpha: 0.18), blurRadius: 10),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/ui/coin.png', width: 20, height: 20),
            const SizedBox(width: 6),
            Text(
              '$coins',
              style: const TextStyle(
                color: LLColors.gold,
                fontWeight: FontWeight.w900,
                fontSize: 15,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WeaponImage extends StatelessWidget {
  const WeaponImage({
    super.key,
    required this.weapon,
    this.skin,
    this.firstPerson = false,
    this.height,
    this.fit = BoxFit.contain,
  });

  final Weapon weapon;
  final Skin? skin;
  final bool firstPerson;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      firstPerson ? weapon.fpAsset : weapon.iconAsset,
      height: height,
      fit: fit,
    );
    final filter = skin?.colorFilter;
    if (filter == null) return img;
    return ColorFiltered(colorFilter: filter, child: img);
  }
}

class NeonButton extends StatelessWidget {
  const NeonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = LLColors.cyan,
    this.icon,
    this.subtitle,
    this.height = 54,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;
  final String? subtitle;
  final double height;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final body = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: enabled
              ? [color, color.withValues(alpha: 0.72)]
              : [Colors.white12, Colors.white10],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: enabled ? Colors.white.withValues(alpha: 0.45) : Colors.white12,
          width: 1.3,
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: enabled ? LLColors.bg : Colors.white38, size: 22),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: enabled ? LLColors.bg : Colors.white38,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    letterSpacing: 1.1,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: enabled ? LLColors.bg.withValues(alpha: 0.8) : Colors.white24,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: body,
      ),
    );
  }
}

Future<void> showHowToPlayDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: LLColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: LLColors.cyan.withValues(alpha: 0.5)),
      ),
      title: const Text(
        'HOW TO PLAY',
        style: TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w900, letterSpacing: 1.2),
      ),
      content: const SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HowRow(
              title: 'AR Aim & Shoot',
              body: 'Your phone is your blaster: look through the camera, put the reticle on a rival, fire. Drag anywhere to aim on desktop or without gyro.',
            ),
            SizedBox(height: 12),
            _HowRow(
              title: 'Hit Zones',
              body: 'Headshots deal double, limbs less. Damage depends on your weapon.',
            ),
            SizedBox(height: 12),
            _HowRow(
              title: 'Solo: Drone Hunt',
              body: 'On your own? Hunt the drones flying around your room in Solo.',
            ),
            SizedBox(height: 12),
            _HowRow(
              title: 'Multiplayer Rooms',
              body: 'One player hosts, others join with the 4-letter code. Everyone on the same Wi-Fi or hotspot.',
            ),
            SizedBox(height: 12),
            _HowRow(
              title: 'Coins & Crates',
              body: 'Play to earn coins and levels; buy new weapons and skins in the armory. You earn a crate every level.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('GOT IT', style: TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
}

class _HowRow extends StatelessWidget {
  const _HowRow({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
        const SizedBox(height: 3),
        Text(body, style: const TextStyle(color: LLColors.muted, fontSize: 12.5, height: 1.35)),
      ],
    );
  }
}

Future<void> showSettingsDialog(BuildContext context, Profile profile) {
  final nameCtrl = TextEditingController(text: profile.playerName);
  var sound = profile.soundOn;
  var flashes = profile.brightFlashes;
  var sens = profile.aimSensitivity;

  return showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        backgroundColor: LLColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: LLColors.pink.withValues(alpha: 0.5)),
        ),
        title: const Text(
          'SETTINGS',
          style: TextStyle(color: LLColors.pink, fontWeight: FontWeight.w900, letterSpacing: 1.2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('CALLSIGN', style: TextStyle(color: LLColors.muted, fontSize: 11, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            TextField(
              controller: nameCtrl,
              maxLength: 14,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: LLColors.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: LLColors.cyan.withValues(alpha: 0.4)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sound effects', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              value: sound,
              activeThumbColor: LLColors.cyan,
              onChanged: (v) => setState(() => sound = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bright flash effects', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              subtitle: const Text(
                'Off softens muzzle flashes and flash grenades.',
                style: TextStyle(color: LLColors.muted, fontSize: 11),
              ),
              value: flashes,
              activeThumbColor: LLColors.pink,
              onChanged: (v) => setState(() => flashes = v),
            ),
            const SizedBox(height: 6),
            Text(
              'Aim sensitivity: ${sens.toStringAsFixed(1)}x',
              style: const TextStyle(color: LLColors.muted, fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Slider(
              value: sens,
              min: 0.4,
              max: 2.5,
              activeColor: LLColors.cyan,
              onChanged: (v) => setState(() => sens = v),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => AppReview.openStoreListing(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: LLColors.gold,
                  side: BorderSide(color: LLColors.gold.withValues(alpha: 0.6)),
                ),
                icon: const Icon(Icons.star_rounded, size: 18),
                label: const Text('RATE APP', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL', style: TextStyle(color: LLColors.muted)),
          ),
          TextButton(
            onPressed: () {
              profile.setSettings(
                name: nameCtrl.text,
                sound: sound,
                flashes: flashes,
                sensitivity: sens,
              );
              Navigator.of(ctx).pop();
            },
            child: const Text('SAVE', style: TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    ),
  );
}
