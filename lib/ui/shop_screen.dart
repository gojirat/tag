import 'package:flutter/material.dart';

import '../core/ads.dart';
import '../core/profile.dart';
import '../core/sfx.dart';
import '../core/store.dart';
import 'widgets.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  Profile get profile => widget.profile;

  void _claimDaily() {
    final gained = profile.claimDaily();
    if (gained == 0) return;
    Sfx.instance.play(SfxClip.kill);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Daily reward claimed: +$gained coins & +1 crate!')),
    );
  }

  void _openCrate() {
    final reward = Store.openCrate(profile);
    if (reward == null) return;
    Sfx.instance.play(SfxClip.boom);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LLColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: LLColors.gold, width: 1.8),
        ),
        title: const Text(
          'CRATE OPENED!',
          textAlign: TextAlign.center,
          style: TextStyle(color: LLColors.gold, fontWeight: FontWeight.w900),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/ui/crate.png', width: 92, height: 80),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/ui/coin.png', width: 24, height: 24),
                const SizedBox(width: 6),
                Text(
                  '+${reward.coins} COINS',
                  style: const TextStyle(color: LLColors.gold, fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ],
            ),
            if (reward.skin != null) ...[
              const SizedBox(height: 8),
              Text(
                'NEW SKIN: ${reward.skin!.name.toUpperCase()}',
                style: TextStyle(color: reward.skin!.accent, fontWeight: FontWeight.w900, fontSize: 15),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('AWESOME', style: TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Future<void> _adCrate() async {
    final shown = await Ads.instance.showRewarded(
      onEarned: () {
        if (profile.grantAdCrate()) {
          Sfx.instance.play(SfxClip.beep);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Free crate added!')),
            );
          }
        }
      },
    );
    if (!shown && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rewarded video is loading. Please try again in a moment.')),
      );
    }
  }

  Future<void> _buyBundle(BundleOffer offer) async {
    final key = 'bundle_${offer.id}';
    final shown = await Ads.instance.showRewarded(
      onEarned: () {
        final unlocked = profile.recordRewardedAdFor(key);
        if (!unlocked) {
          Sfx.instance.play(SfxClip.beep);
          return;
        }
        profile.addCoins(offer.coins);
        profile.crates += offer.crates;
        for (final wid in offer.weaponIds) {
          profile.grantWeapon(wid);
        }
        for (final sid in offer.skinIds) {
          profile.grantSkin(sid);
        }
        Sfx.instance.play(SfxClip.kill);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${offer.title} unlocked!')),
          );
        }
      },
    );
    if (!shown && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rewarded video is loading. Please try again in a moment.')),
      );
    }
  }

  Future<void> _buyCoinPack(CoinPack pack) async {
    final key = 'coins_${pack.id}';
    final shown = await Ads.instance.showRewarded(
      onEarned: () {
        final unlocked = profile.recordRewardedAdFor(key, resetOnUnlock: true);
        if (!unlocked) {
          Sfx.instance.play(SfxClip.beep);
          return;
        }
        profile.addCoins(pack.coins);
        Sfx.instance.play(SfxClip.kill);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('+${pack.coins} coins unlocked!')),
          );
        }
      },
    );
    if (!shown && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rewarded video is loading. Please try again in a moment.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: profile,
      builder: (context, _) => Scaffold(
        backgroundColor: LLColors.bg,
        appBar: AppBar(
          backgroundColor: LLColors.bg,
          foregroundColor: Colors.white,
          title: const Text(
            'SHOP',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: CoinChip(coins: profile.coins),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 26),
          children: [
            // Daily Reward Card
            _card(
              borderColor: LLColors.green,
              child: Row(
                children: [
                  Image.asset('assets/ui/coin.png', width: 46, height: 46),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DAILY REWARD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                        Text('+100 coins & +1 crate every day', style: TextStyle(color: LLColors.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  NeonButton(
                    label: profile.canClaimDaily ? 'CLAIM' : 'COME BACK TOMORROW',
                    color: LLColors.green,
                    height: 40,
                    expanded: false,
                    onPressed: profile.canClaimDaily ? _claimDaily : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Crates Card
            _card(
              borderColor: LLColors.gold,
              child: Column(
                children: [
                  Row(
                    children: [
                      Image.asset('assets/ui/crate.png', width: 58, height: 50),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CRATES (${profile.crates})',
                              style: const TextStyle(color: LLColors.gold, fontWeight: FontWeight.w900, fontSize: 16),
                            ),
                            const Text(
                              'You earn a crate every level. Coins or a skin inside; crates are never sold.',
                              style: TextStyle(color: LLColors.muted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: NeonButton(
                          label: profile.crates > 0 ? 'OPEN CRATE' : 'NO CRATES',
                          color: LLColors.gold,
                          height: 44,
                          onPressed: profile.crates > 0 ? _openCrate : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: NeonButton(
                          label: profile.remainingAdCrates > 0
                              ? 'FREE CRATE (${profile.remainingAdCrates})'
                              : 'COME BACK',
                          color: LLColors.cyan,
                          height: 44,
                          onPressed: profile.remainingAdCrates > 0 ? _adCrate : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'PACKS',
              style: TextStyle(color: LLColors.muted, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.4),
            ),
            const SizedBox(height: 8),
            ...Store.bundles.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _card(
                  borderColor: b.id == 'll_gold_pack' ? LLColors.gold : LLColors.pink,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (b.badge != null)
                              Text(
                                b.badge!,
                                style: const TextStyle(color: LLColors.gold, fontSize: 10, fontWeight: FontWeight.w900),
                              ),
                            Text(
                              b.title,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                            Text(b.subtitle, style: const TextStyle(color: LLColors.muted, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      NeonButton(
                        label: profile.adsWatchedFor('bundle_${b.id}') >= kUnlockAdsRequired
                            ? 'UNLOCKED'
                            : '${profile.adsWatchedFor('bundle_${b.id}')}/$kUnlockAdsRequired ADS',
                        icon: profile.adsWatchedFor('bundle_${b.id}') >= kUnlockAdsRequired
                            ? Icons.check_rounded
                            : Icons.play_circle_fill_rounded,
                        color: b.id == 'll_gold_pack' ? LLColors.gold : LLColors.pink,
                        height: 42,
                        expanded: false,
                        onPressed: profile.adsWatchedFor('bundle_${b.id}') >= kUnlockAdsRequired
                            ? null
                            : () => _buyBundle(b),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            const Text(
              'COINS',
              style: TextStyle(color: LLColors.muted, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.4),
            ),
            const SizedBox(height: 8),
            ...Store.coinPacks.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _card(
                  borderColor: LLColors.cyan.withValues(alpha: 0.6),
                  child: Row(
                    children: [
                      Image.asset('assets/ui/coin.png', width: 34, height: 34),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          c.title,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                        ),
                      ),
                      NeonButton(
                        label: '${profile.adsWatchedFor('coins_${c.id}')}/$kUnlockAdsRequired ADS',
                        icon: Icons.play_circle_fill_rounded,
                        color: LLColors.cyan,
                        height: 40,
                        expanded: false,
                        onPressed: () => _buyCoinPack(c),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Color borderColor, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: LLColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor.withValues(alpha: 0.55), width: 1.3),
      ),
      child: child,
    );
  }
}
