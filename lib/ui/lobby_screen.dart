import 'package:flutter/material.dart';

import '../core/ads.dart';
import '../core/profile.dart';
import '../core/room_code.dart';
import '../core/sfx.dart';
import '../game/rules.dart';
import '../net/session.dart';
import 'armory_screen.dart';
import 'match_screen.dart';
import 'shop_screen.dart';
import 'solo_screen.dart';
import 'widgets.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> with WidgetsBindingObserver {
  final _codeCtrl = TextEditingController();
  bool _busy = false;
  String? _status;
  MatchSession? _session;

  Profile get profile => widget.profile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Ads.instance.showAppOpenIfReady();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _codeCtrl.dispose();
    _session?.removeListener(_onState);
    super.dispose();
  }

  void _onState() {
    if (!mounted) return;
    final s = _session;
    if (s != null && s.snapshot.inMatch) {
      s.removeListener(_onState);
      Navigator.of(context)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => MatchScreen(profile: profile, session: s),
            ),
          )
          .then((_) {
            if (!mounted) return;
            setState(() {
              _session = null;
              _status = null;
            });
          });
      return;
    }
    setState(() {});
  }

  Future<void> _host() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final session = await HostSession.create(
        playerName: profile.playerName,
        weaponId: profile.equippedWeaponId,
        mode: GameMode.ffa,
      );
      session.addListener(_onState);
      await Sfx.instance.play(SfxClip.beep);
      setState(() {
        _session = session;
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _busy = false;
        _status = 'Could not host room: $e';
      });
    }
  }

  Future<void> _join() async {
    final err = RoomCode.validate(_codeCtrl.text);
    if (err != null) {
      setState(() => _status = err);
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Searching same Wi-Fi...';
    });
    try {
      final session = await ClientSession.join(
        code: _codeCtrl.text,
        playerName: profile.playerName,
        weaponId: profile.equippedWeaponId,
      );
      session.addListener(_onState);
      await Sfx.instance.play(SfxClip.beep);
      setState(() {
        _session = session;
        _busy = false;
        _status = null;
      });
    } catch (e) {
      setState(() {
        _busy = false;
        _status = e.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  void _leave() {
    _session?.removeListener(_onState);
    _session?.leave();
    setState(() {
      _session = null;
      _status = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: profile,
      builder: (context, _) => Scaffold(
        backgroundColor: LLColors.bg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/ui/key_wide.jpg', fit: BoxFit.cover),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    LLColors.bg.withValues(alpha: 0.78),
                    LLColors.bg.withValues(alpha: 0.62),
                    LLColors.bg.withValues(alpha: 0.96),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _topBar(context),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
                      child: _session != null ? _roomPanel(_session!) : _mainPanel(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xCC0C1330),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LLColors.cyan.withValues(alpha: 0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'LV ${profile.level}',
                  style: const TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w900, fontSize: 12),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 54,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: profile.levelProgress,
                      minHeight: 6,
                      backgroundColor: Colors.white12,
                      color: LLColors.cyan,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          CoinChip(
            coins: profile.coins,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ShopScreen(profile: profile)),
            ),
          ),
          IconButton(
            tooltip: 'How to play',
            onPressed: () => showHowToPlayDialog(context),
            icon: const Icon(Icons.help_outline_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => showSettingsDialog(context, profile),
            icon: const Icon(Icons.settings_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _mainPanel(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 10),
        const ArenaLogo(),
        const SizedBox(height: 10),
        const Text(
          'REAL WORLD MULTIPLAYER BATTLES',
          style: TextStyle(
            color: LLColors.cyan,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 20),

        // Solo Drone Hunt Hero Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xCC0D1638),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LLColors.cyan.withValues(alpha: 0.55), width: 1.4),
            boxShadow: [
              BoxShadow(color: LLColors.cyan.withValues(alpha: 0.14), blurRadius: 20),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Image.asset('assets/ui/drone_striker.png', width: 58, height: 50),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SOLO: DRONE HUNT',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          profile.bestWave > 0
                              ? 'Best wave: ${profile.bestWave} • Kills: ${profile.totalKills}'
                              : 'Hunt drones flying around your room!',
                          style: const TextStyle(color: LLColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              NeonButton(
                label: 'PLAY SOLO',
                icon: Icons.radar_rounded,
                color: LLColors.cyan,
                onPressed: () {
                  Sfx.instance.play(SfxClip.go);
                  Ads.instance.showBeforeSolo(
                    onComplete: () {
                      if (!mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => SoloScreen(profile: profile)),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Multiplayer Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xCC0D1638),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LLColors.pink.withValues(alpha: 0.5), width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.wifi_tethering_rounded, color: LLColors.pink, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'FREE FOR ALL',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Everyone joins the same Wi-Fi, or one phone\'s personal hotspot.',
                style: TextStyle(color: LLColors.muted, fontSize: 11.5),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: NeonButton(
                      label: 'HOST',
                      icon: Icons.add_circle_outline_rounded,
                      color: LLColors.pink,
                      height: 48,
                      onPressed: _busy ? null : _host,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _codeCtrl,
                      maxLength: 4,
                      textCapitalization: TextCapitalization.characters,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        letterSpacing: 3,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'CODE',
                        hintStyle: const TextStyle(color: Colors.white24, letterSpacing: 2),
                        filled: true,
                        fillColor: LLColors.bg,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: LLColors.pink.withValues(alpha: 0.4)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  NeonButton(
                    label: 'JOIN',
                    color: LLColors.gold,
                    height: 48,
                    expanded: false,
                    onPressed: _busy ? null : _join,
                  ),
                ],
              ),
              if (_status != null) ...[
                const SizedBox(height: 8),
                Text(
                  _status!,
                  style: const TextStyle(color: LLColors.gold, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Bottom Nav Buttons: Armory & Shop
        Row(
          children: [
            Expanded(
              child: _NavTile(
                title: 'ARMORY',
                subtitle: profile.equippedWeapon.name.toUpperCase(),
                color: LLColors.cyan,
                child: WeaponImage(
                  weapon: profile.equippedWeapon,
                  skin: profile.equippedSkin,
                  height: 42,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ArmoryScreen(profile: profile)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NavTile(
                title: 'SHOP',
                subtitle: profile.crates > 0 ? '${profile.crates} CRATE READY' : 'DAILY & PACKS',
                color: LLColors.gold,
                badge: profile.crates > 0 ? '${profile.crates}' : (profile.canClaimDaily ? '!' : null),
                child: Image.asset('assets/ui/crate.png', height: 42),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ShopScreen(profile: profile)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _roomPanel(MatchSession session) {
    final snap = session.snapshot;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xE60D1638),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: LLColors.cyan.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            'ROOM CODE',
            style: TextStyle(color: LLColors.muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.6),
          ),
          const SizedBox(height: 4),
          Text(
            snap.code,
            style: const TextStyle(
              color: LLColors.cyan,
              fontSize: 42,
              fontWeight: FontWeight.w900,
              letterSpacing: 10,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'PLAYERS',
            style: TextStyle(color: LLColors.muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.6),
          ),
          const SizedBox(height: 8),
          ...snap.players.map(
            (p) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: LLColors.bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.isHost ? LLColors.gold.withValues(alpha: 0.6) : Colors.white12),
              ),
              child: Row(
                children: [
                  Icon(
                    p.isHost ? Icons.star_rounded : Icons.person_rounded,
                    color: p.isHost ? LLColors.gold : LLColors.cyan,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(p.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text(p.weaponId.toUpperCase(), style: const TextStyle(color: LLColors.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (session.isHost)
            NeonButton(
              label: 'START MATCH',
              icon: Icons.play_arrow_rounded,
              color: LLColors.pink,
              onPressed: () {
                Sfx.instance.play(SfxClip.go);
                session.startMatch();
              },
            )
          else
            const Text(
              'Waiting for host to start...',
              style: TextStyle(color: LLColors.cyan, fontWeight: FontWeight.w700),
            ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _leave,
            child: const Text('LEAVE ROOM', style: TextStyle(color: LLColors.muted, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.child,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String subtitle;
  final Color color;
  final Widget child;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xCC0D1638),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withValues(alpha: 0.55), width: 1.4),
            ),
            child: Column(
              children: [
                child,
                const SizedBox(height: 6),
                Text(
                  title,
                  style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: LLColors.muted, fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              top: -6,
              right: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: LLColors.pink,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
