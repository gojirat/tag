import 'dart:math' as math;

import '../game/weapons.dart';
import 'profile.dart';

class CoinPack {
  const CoinPack({
    required this.id,
    required this.title,
    required this.coins,
    required this.priceLabel,
    this.badge,
  });

  final String id;
  final String title;
  final int coins;
  final String priceLabel;
  final String? badge;
}

class BundleOffer {
  const BundleOffer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.priceLabel,
    this.coins = 0,
    this.crates = 0,
    this.weaponIds = const [],
    this.skinIds = const [],
    this.badge,
  });

  final String id;
  final String title;
  final String subtitle;
  final String priceLabel;
  final int coins;
  final int crates;
  final List<String> weaponIds;
  final List<String> skinIds;
  final String? badge;
}

class CrateReward {
  const CrateReward({required this.coins, this.skin});

  final int coins;
  final Skin? skin;
}

class Store {
  const Store._();

  static const List<CoinPack> coinPacks = [
    CoinPack(
      id: 'll_coins_500',
      title: '500 COINS',
      coins: 500,
      priceLabel: r'$0.99',
    ),
    CoinPack(
      id: 'll_coins_1500',
      title: '1,500 COINS',
      coins: 1500,
      priceLabel: r'$2.49',
      badge: 'POPULAR',
    ),
    CoinPack(
      id: 'll_coins_5000',
      title: '5,000 COINS',
      coins: 5000,
      priceLabel: r'$6.99',
      badge: 'BEST VALUE',
    ),
  ];

  static const List<BundleOffer> bundles = [
    BundleOffer(
      id: 'll_starter_pack',
      title: 'STARTER PACK',
      subtitle: 'Ari SMG + 600 Coins + 1 Crate',
      priceLabel: r'$1.99',
      coins: 600,
      crates: 1,
      weaponIds: ['ari'],
      badge: 'STARTER',
    ),
    BundleOffer(
      id: 'll_sharpshooter_pack',
      title: 'SHARPSHOOTER PACK',
      subtitle: 'Kartal Rail Sniper + 1,000 Coins + 2 Crates',
      priceLabel: r'$4.99',
      coins: 1000,
      crates: 2,
      weaponIds: ['kartal'],
      badge: 'POPULAR',
    ),
    BundleOffer(
      id: 'll_gold_pack',
      title: 'GOLD PACK',
      subtitle: 'Only here: every blaster in gold. + 2,500 Coins',
      priceLabel: r'$9.99',
      coins: 2500,
      crates: 3,
      skinIds: ['gold'],
      badge: 'BEST VALUE',
    ),
  ];

  /// Opens a single reward crate from [profile]. Returns null if none left.
  static CrateReward? openCrate(Profile profile, [math.Random? rng]) {
    if (profile.crates <= 0) return null;
    final r = rng ?? math.Random();
    profile.crates -= 1;

    final unownedCrateSkins = kSkins
        .where((s) => s.crateOnly && !profile.ownedSkins.contains(s.id))
        .toList();

    Skin? wonSkin;
    var coins = 120 + r.nextInt(180);

    if (unownedCrateSkins.isNotEmpty && r.nextDouble() < 0.42) {
      wonSkin = unownedCrateSkins[r.nextInt(unownedCrateSkins.length)];
      profile.ownedSkins.add(wonSkin.id);
      coins = 75;
    }

    profile.coins += coins;
    profile.save();
    return CrateReward(coins: coins, skin: wonSkin);
  }
}
