import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/rules.dart';
import '../game/weapons.dart';

const int kUnlockAdsRequired = 3;

class Profile extends ChangeNotifier {
  Profile({
    this.playerName = 'AGENT',
    this.coins = 300,
    this.xp = 0,
    this.level = 1,
    this.crates = 1,
    this.bestWave = 0,
    this.totalKills = 0,
    this.matchesWon = 0,
    this.equippedWeaponId = 'cakmak',
    this.equippedSkinId = 'default',
    Set<String>? ownedWeapons,
    Set<String>? ownedSkins,
    Map<String, int>? adProgress,
    this.soundOn = true,
    this.brightFlashes = true,
    this.aimSensitivity = 1.0,
    this.dailyClaimDay = '',
    this.adCrateDay = '',
    this.adCratesLeft = 2,
    this.reviewRequested = false,
  }) : ownedWeapons = ownedWeapons ?? {'cakmak'},
       ownedSkins = ownedSkins ?? {'default'},
       adProgress = adProgress ?? {};

  String playerName;
  int coins;
  int xp;
  int level;
  int crates;
  int bestWave;
  int totalKills;
  int matchesWon;
  String equippedWeaponId;
  String equippedSkinId;
  final Set<String> ownedWeapons;
  final Set<String> ownedSkins;
  final Map<String, int> adProgress;
  bool soundOn;
  bool brightFlashes;
  double aimSensitivity;
  String dailyClaimDay;
  String adCrateDay;
  int adCratesLeft;
  bool reviewRequested;

  Weapon get equippedWeapon => weaponById(equippedWeaponId);
  Skin get equippedSkin => skinById(equippedSkinId);

  int get xpToNext => Rules.xpForLevel(level);
  double get levelProgress => (xp / xpToNext).clamp(0.0, 1.0);

  int adsWatchedFor(String key) => adProgress[key] ?? 0;

  /// Records one completed rewarded ad for [key]. Returns true when the
  /// required 3 ads have been reached (and resets progress for repeatable
  /// coin packs).
  bool recordRewardedAdFor(String key, {bool resetOnUnlock = false}) {
    final next = adsWatchedFor(key) + 1;
    if (next >= kUnlockAdsRequired) {
      if (resetOnUnlock) {
        adProgress.remove(key);
      } else {
        adProgress[key] = kUnlockAdsRequired;
      }
      notifyListeners();
      save();
      return true;
    }
    adProgress[key] = next;
    notifyListeners();
    save();
    return false;
  }

  void markReviewRequested() {
    reviewRequested = true;
    notifyListeners();
    save();
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  bool get canClaimDaily => dailyClaimDay != _today;

  int get remainingAdCrates {
    if (adCrateDay != _today) return 2;
    return adCratesLeft;
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      playerName = prefs.getString('playerName') ?? playerName;
      coins = prefs.getInt('coins') ?? coins;
      xp = prefs.getInt('xp') ?? xp;
      level = prefs.getInt('level') ?? level;
      crates = prefs.getInt('crates') ?? crates;
      bestWave = prefs.getInt('bestWave') ?? bestWave;
      totalKills = prefs.getInt('totalKills') ?? totalKills;
      matchesWon = prefs.getInt('matchesWon') ?? matchesWon;
      equippedWeaponId = prefs.getString('equippedWeaponId') ?? equippedWeaponId;
      equippedSkinId = prefs.getString('equippedSkinId') ?? equippedSkinId;
      final ow = prefs.getStringList('ownedWeapons');
      if (ow != null && ow.isNotEmpty) {
        ownedWeapons
          ..clear()
          ..addAll(ow);
      }
      final os = prefs.getStringList('ownedSkins');
      if (os != null && os.isNotEmpty) {
        ownedSkins
          ..clear()
          ..addAll(os);
      }
      final ap = prefs.getString('adProgress');
      if (ap != null && ap.isNotEmpty) {
        final decoded = jsonDecode(ap) as Map<String, dynamic>;
        adProgress
          ..clear()
          ..addAll(decoded.map((k, v) => MapEntry(k, (v as num).toInt())));
      }
      soundOn = prefs.getBool('soundOn') ?? soundOn;
      brightFlashes = prefs.getBool('brightFlashes') ?? brightFlashes;
      aimSensitivity = prefs.getDouble('aimSensitivity') ?? aimSensitivity;
      dailyClaimDay = prefs.getString('dailyClaimDay') ?? '';
      adCrateDay = prefs.getString('adCrateDay') ?? '';
      adCratesLeft = prefs.getInt('adCratesLeft') ?? 2;
      reviewRequested = prefs.getBool('reviewRequested') ?? false;
      notifyListeners();
    } catch (_) {
      // Fall back to in-memory defaults.
    }
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('playerName', playerName);
      await prefs.setInt('coins', coins);
      await prefs.setInt('xp', xp);
      await prefs.setInt('level', level);
      await prefs.setInt('crates', crates);
      await prefs.setInt('bestWave', bestWave);
      await prefs.setInt('totalKills', totalKills);
      await prefs.setInt('matchesWon', matchesWon);
      await prefs.setString('equippedWeaponId', equippedWeaponId);
      await prefs.setString('equippedSkinId', equippedSkinId);
      await prefs.setStringList('ownedWeapons', ownedWeapons.toList());
      await prefs.setStringList('ownedSkins', ownedSkins.toList());
      await prefs.setString('adProgress', jsonEncode(adProgress));
      await prefs.setBool('soundOn', soundOn);
      await prefs.setBool('brightFlashes', brightFlashes);
      await prefs.setDouble('aimSensitivity', aimSensitivity);
      await prefs.setString('dailyClaimDay', dailyClaimDay);
      await prefs.setString('adCrateDay', adCrateDay);
      await prefs.setInt('adCratesLeft', adCratesLeft);
      await prefs.setBool('reviewRequested', reviewRequested);
    } catch (_) {
      // Ignore persistence failures on unsupported environments.
    }
  }

  void addCoins(int amount) {
    coins = (coins + amount).clamp(0, 9999999);
    notifyListeners();
    save();
  }

  int addXp(int amount) {
    xp += amount;
    var levelsGained = 0;
    while (xp >= xpToNext) {
      xp -= xpToNext;
      level += 1;
      crates += 1; // You earn a crate every level.
      levelsGained += 1;
    }
    notifyListeners();
    save();
    return levelsGained;
  }

  bool canBuyWeapon(Weapon w) => !ownedWeapons.contains(w.id) && coins >= w.price;

  bool buyWeapon(Weapon w) {
    if (!canBuyWeapon(w)) return false;
    coins -= w.price;
    ownedWeapons.add(w.id);
    equippedWeaponId = w.id;
    notifyListeners();
    save();
    return true;
  }

  void grantWeapon(String id) {
    ownedWeapons.add(id);
    equippedWeaponId = id;
    notifyListeners();
    save();
  }

  void equipWeapon(String id) {
    if (!ownedWeapons.contains(id)) return;
    equippedWeaponId = id;
    notifyListeners();
    save();
  }

  bool buySkin(Skin s) {
    if (s.isExclusive || ownedSkins.contains(s.id) || coins < s.price) return false;
    coins -= s.price;
    ownedSkins.add(s.id);
    equippedSkinId = s.id;
    notifyListeners();
    save();
    return true;
  }

  void grantSkin(String id) {
    ownedSkins.add(id);
    equippedSkinId = id;
    notifyListeners();
    save();
  }

  void equipSkin(String id) {
    if (!ownedSkins.contains(id)) return;
    equippedSkinId = id;
    notifyListeners();
    save();
  }

  void recordSolo({required int wave, required int kills}) {
    if (wave > bestWave) bestWave = wave;
    totalKills += kills;
    notifyListeners();
    save();
  }

  void recordMatch({required bool won, required int kills}) {
    if (won) matchesWon += 1;
    totalKills += kills;
    notifyListeners();
    save();
  }

  int claimDaily() {
    if (!canClaimDaily) return 0;
    dailyClaimDay = _today;
    const reward = 100;
    coins += reward;
    crates += 1;
    notifyListeners();
    save();
    return reward;
  }

  bool grantAdCrate() {
    final today = _today;
    if (adCrateDay != today) {
      adCrateDay = today;
      adCratesLeft = 2;
    }
    if (adCratesLeft <= 0) return false;
    adCratesLeft -= 1;
    crates += 1;
    notifyListeners();
    save();
    return true;
  }

  void setSettings({
    String? name,
    bool? sound,
    bool? flashes,
    double? sensitivity,
  }) {
    if (name != null && name.trim().isNotEmpty) {
      playerName = name.trim().toUpperCase().substring(
        0,
        name.trim().length.clamp(1, 14),
      );
    }
    if (sound != null) soundOn = sound;
    if (flashes != null) brightFlashes = flashes;
    if (sensitivity != null) aimSensitivity = sensitivity.clamp(0.4, 2.5);
    notifyListeners();
    save();
  }
}
