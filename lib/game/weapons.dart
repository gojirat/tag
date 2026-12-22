import 'package:flutter/material.dart';

enum WeaponClass { pistol, smg, shotgun, rifle, heavy, sniper }

class Skin {
  const Skin({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.accent,
    this.tint,
    this.crateOnly = false,
    this.goldPackOnly = false,
    this.hueShift = 0,
  });

  final String id;
  final String name;
  final String description;
  final int price;
  final Color accent;
  final Color? tint;
  final bool crateOnly;
  final bool goldPackOnly;
  final double hueShift;

  bool get isExclusive => crateOnly || goldPackOnly;

  ColorFilter? get colorFilter {
    if (tint == null) return null;
    return ColorFilter.mode(tint!, BlendMode.modulate);
  }
}

class Weapon {
  const Weapon({
    required this.id,
    required this.name,
    required this.weaponClass,
    required this.description,
    required this.damage,
    required this.fireRate,
    required this.magSize,
    required this.reloadSeconds,
    required this.spread,
    required this.pellets,
    required this.price,
    required this.recoil,
    required this.auto,
    required this.laserColor,
  });

  final String id;
  final String name;
  final WeaponClass weaponClass;
  final String description;
  final int damage;
  final double fireRate; // shots per second
  final int magSize;
  final double reloadSeconds;
  final double spread; // degrees
  final int pellets;
  final int price;
  final double recoil;
  final bool auto;
  final Color laserColor;

  String get fpAsset => 'assets/weapons/${id}_fp.png';
  String get iconAsset => 'assets/weapons/${id}_icon.png';
  String get classLabel => weaponClass.name.toUpperCase();
  double get shotInterval => 1.0 / fireRate;
}

const List<Weapon> kWeapons = [
  Weapon(
    id: 'cakmak',
    name: 'Cakmak',
    weaponClass: WeaponClass.pistol,
    description: 'Reliable sidearm with crisp accuracy and fast reload.',
    damage: 24,
    fireRate: 4.5,
    magSize: 12,
    reloadSeconds: 1.15,
    spread: 1.0,
    pellets: 1,
    price: 0,
    recoil: 0.9,
    auto: false,
    laserColor: Color(0xFF00E5FF),
  ),
  Weapon(
    id: 'ari',
    name: 'Ari',
    weaponClass: WeaponClass.smg,
    description: 'Rapid-fire pulse SMG built for close-range swarms.',
    damage: 15,
    fireRate: 10.5,
    magSize: 28,
    reloadSeconds: 1.4,
    spread: 3.2,
    pellets: 1,
    price: 450,
    recoil: 0.65,
    auto: true,
    laserColor: Color(0xFF00FFB3),
  ),
  Weapon(
    id: 'sacma',
    name: 'Sacma',
    weaponClass: WeaponClass.shotgun,
    description: 'Multi-beam scatter blaster that shreds nearby targets.',
    damage: 14,
    fireRate: 1.35,
    magSize: 6,
    reloadSeconds: 1.75,
    spread: 7.5,
    pellets: 5,
    price: 750,
    recoil: 1.8,
    auto: false,
    laserColor: Color(0xFFFF7A2F),
  ),
  Weapon(
    id: 'poyraz',
    name: 'Poyraz',
    weaponClass: WeaponClass.rifle,
    description: 'Balanced tactical rifle with tight burst precision.',
    damage: 26,
    fireRate: 6.4,
    magSize: 24,
    reloadSeconds: 1.55,
    spread: 1.8,
    pellets: 1,
    price: 1100,
    recoil: 1.05,
    auto: true,
    laserColor: Color(0xFF4FC3F7),
  ),
  Weapon(
    id: 'gurz',
    name: 'Gurz',
    weaponClass: WeaponClass.heavy,
    description: 'Heavy plasma repeater with a huge magazine and punch.',
    damage: 30,
    fireRate: 5.2,
    magSize: 40,
    reloadSeconds: 2.1,
    spread: 2.8,
    pellets: 1,
    price: 1650,
    recoil: 1.25,
    auto: true,
    laserColor: Color(0xFFFF2A85),
  ),
  Weapon(
    id: 'kartal',
    name: 'Kartal',
    weaponClass: WeaponClass.sniper,
    description: 'High-voltage rail sniper with devastating headshots.',
    damage: 78,
    fireRate: 1.0,
    magSize: 5,
    reloadSeconds: 1.9,
    spread: 0.25,
    pellets: 1,
    price: 2200,
    recoil: 2.1,
    auto: false,
    laserColor: Color(0xFFB388FF),
  ),
];

const List<Skin> kSkins = [
  Skin(
    id: 'default',
    name: 'Factory',
    description: 'Standard Laserloft matte finish.',
    price: 0,
    accent: Color(0xFF00E5FF),
  ),
  Skin(
    id: 'neon_pink',
    name: 'Pulse Pink',
    description: 'Hot magenta arena coating.',
    price: 350,
    accent: Color(0xFFFF2A85),
    tint: Color(0xFFFF8EC4),
  ),
  Skin(
    id: 'arctic',
    name: 'Arctic Cyan',
    description: 'Glacial high-contrast sheen.',
    price: 450,
    accent: Color(0xFF80F2FF),
    tint: Color(0xFFB8FAFF),
  ),
  Skin(
    id: 'toxic',
    name: 'Volt Green',
    description: 'Overcharged emerald optics.',
    price: 550,
    accent: Color(0xFF00FF88),
    tint: Color(0xFF9BFFCE),
  ),
  Skin(
    id: 'solar',
    name: 'Solar Flare',
    description: 'Superheated amber finish.',
    price: 700,
    accent: Color(0xFFFFA000),
    tint: Color(0xFFFFC97A),
  ),
  Skin(
    id: 'void',
    name: 'Void Violet',
    description: 'Deep-space stealth alloy.',
    price: 0,
    accent: Color(0xFFB388FF),
    tint: Color(0xFFCBB2FF),
    crateOnly: true,
  ),
  Skin(
    id: 'crimson',
    name: 'Crimson Ops',
    description: 'Found inside reward crates.',
    price: 0,
    accent: Color(0xFFFF3D5A),
    tint: Color(0xFFFF8D9E),
    crateOnly: true,
  ),
  Skin(
    id: 'gold',
    name: 'Gold',
    description: 'Only here: every blaster in gold.',
    price: 0,
    accent: Color(0xFFFFD54F),
    tint: Color(0xFFFFD54F),
    goldPackOnly: true,
  ),
];

Weapon weaponById(String id) =>
    kWeapons.firstWhere((w) => w.id == id, orElse: () => kWeapons.first);

Skin skinById(String id) =>
    kSkins.firstWhere((s) => s.id == id, orElse: () => kSkins.first);
