import 'package:flutter/material.dart';

import '../core/ads.dart';
import '../core/profile.dart';
import '../core/sfx.dart';
import '../game/weapons.dart';
import 'widgets.dart';

class ArmoryScreen extends StatefulWidget {
  const ArmoryScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<ArmoryScreen> createState() => _ArmoryScreenState();
}

class _ArmoryScreenState extends State<ArmoryScreen> {
  int _tab = 0; // 0 = weapons, 1 = skins
  late String _selectedWeaponId;

  Profile get profile => widget.profile;

  @override
  void initState() {
    super.initState();
    _selectedWeaponId = profile.equippedWeaponId;
  }

  @override
  Widget build(BuildContext context) {
    final selectedWeapon = weaponById(_selectedWeaponId);
    return ListenableBuilder(
      listenable: profile,
      builder: (context, _) => Scaffold(
        backgroundColor: LLColors.bg,
        appBar: AppBar(
          backgroundColor: LLColors.bg,
          foregroundColor: Colors.white,
          title: const Text(
            'ARMORY',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: CoinChip(coins: profile.coins),
            ),
          ],
        ),
        body: Column(
          children: [
            // Hero preview
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF13204F), Color(0xFF0A122E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: selectedWeapon.laserColor.withValues(alpha: 0.6)),
              ),
              child: Column(
                children: [
                  WeaponImage(
                    weapon: selectedWeapon,
                    skin: profile.equippedSkin,
                    height: 92,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        selectedWeapon.name.toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1.1),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: selectedWeapon.laserColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          selectedWeapon.classLabel,
                          style: TextStyle(color: selectedWeapon.laserColor, fontSize: 10, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _statBar('DMG', (selectedWeapon.damage * selectedWeapon.pellets) / 80, LLColors.pink)),
                      const SizedBox(width: 10),
                      Expanded(child: _statBar('ROF', selectedWeapon.fireRate / 11, LLColors.cyan)),
                      const SizedBox(width: 10),
                      Expanded(child: _statBar('MAG', selectedWeapon.magSize / 40, LLColors.gold)),
                    ],
                  ),
                ],
              ),
            ),

            // Tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _tabBtn('BLASTERS', _tab == 0, () => setState(() => _tab = 0)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _tabBtn('SKINS', _tab == 1, () => setState(() => _tab = 1)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            Expanded(
              child: _tab == 0 ? _weaponsList() : _skinsList(selectedWeapon),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? LLColors.cyan.withValues(alpha: 0.2) : LLColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? LLColors.cyan : Colors.white12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? LLColors.cyan : LLColors.muted,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }

  Future<void> _watchAdToUnlockWeapon(Weapon w) async {
    final key = 'weapon_${w.id}';
    final shown = await Ads.instance.showRewarded(
      onEarned: () {
        final unlocked = profile.recordRewardedAdFor(key);
        if (unlocked) {
          profile.grantWeapon(w.id);
          Sfx.instance.play(SfxClip.kill);
        } else {
          Sfx.instance.play(SfxClip.beep);
        }
      },
    );
    if (!shown && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rewarded video is loading. Please try again in a moment.')),
      );
    }
  }

  Future<void> _watchAdToUnlockSkin(Skin s) async {
    final key = 'skin_${s.id}';
    final shown = await Ads.instance.showRewarded(
      onEarned: () {
        final unlocked = profile.recordRewardedAdFor(key);
        if (unlocked) {
          profile.grantSkin(s.id);
          Sfx.instance.play(SfxClip.kill);
        } else {
          Sfx.instance.play(SfxClip.beep);
        }
      },
    );
    if (!shown && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rewarded video is loading. Please try again in a moment.')),
      );
    }
  }

  Widget _weaponsList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: kWeapons.length,
      itemBuilder: (context, i) {
        final w = kWeapons[i];
        final owned = profile.ownedWeapons.contains(w.id);
        final equipped = profile.equippedWeaponId == w.id;
        return GestureDetector(
          onTap: () => setState(() => _selectedWeaponId = w.id),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _selectedWeaponId == w.id ? LLColors.surfaceAlt : LLColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: equipped
                    ? LLColors.cyan
                    : (_selectedWeaponId == w.id ? Colors.white38 : Colors.white12),
              ),
            ),
            child: Row(
              children: [
                WeaponImage(weapon: w, height: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.name.toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                      ),
                      Text(
                        w.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: LLColors.muted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (equipped)
                  _pill('EQUIPPED', LLColors.cyan)
                else if (owned)
                  _actionPill('EQUIP', LLColors.green, () {
                    profile.equipWeapon(w.id);
                    Sfx.instance.play(SfxClip.beep);
                  })
                else
                  _actionPill(
                    '${profile.adsWatchedFor('weapon_${w.id}')}/$kUnlockAdsRequired ADS',
                    LLColors.gold,
                    () => _watchAdToUnlockWeapon(w),
                    icon: Icons.play_circle_fill_rounded,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _skinsList(Weapon selectedWeapon) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: kSkins.length,
      itemBuilder: (context, i) {
        final s = kSkins[i];
        final owned = profile.ownedSkins.contains(s.id);
        final equipped = profile.equippedSkinId == s.id;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: LLColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: equipped ? s.accent : Colors.white12),
          ),
          child: Row(
            children: [
              WeaponImage(weapon: selectedWeapon, skin: s, height: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name.toUpperCase(),
                      style: TextStyle(color: s.accent, fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                    Text(
                      s.isExclusive
                          ? 'This skin comes from crates or the Gold Pack.'
                          : s.description,
                      style: const TextStyle(color: LLColors.muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (equipped)
                _pill('EQUIPPED', s.accent)
              else if (owned)
                _actionPill('EQUIP', LLColors.green, () {
                  profile.equipSkin(s.id);
                  Sfx.instance.play(SfxClip.beep);
                })
              else
                _actionPill(
                  '${profile.adsWatchedFor('skin_${s.id}')}/$kUnlockAdsRequired ADS',
                  LLColors.gold,
                  () => _watchAdToUnlockSkin(s),
                  icon: Icons.play_circle_fill_rounded,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _statBar(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: LLColors.muted, fontSize: 10, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value.clamp(0.08, 1.0),
            minHeight: 6,
            backgroundColor: Colors.white12,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 11)),
    );
  }

  Widget _actionPill(String label, Color color, VoidCallback onTap, {bool coin = false, IconData? icon}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: LLColors.bg, size: 15),
              const SizedBox(width: 4),
            ] else if (coin) ...[
              Image.asset('assets/ui/coin.png', width: 14, height: 14),
              const SizedBox(width: 4),
            ],
            Text(label, style: const TextStyle(color: LLColors.bg, fontWeight: FontWeight.w900, fontSize: 11.5)),
          ],
        ),
      ),
    );
  }
}
