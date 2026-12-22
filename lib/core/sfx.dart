import 'package:audioplayers/audioplayers.dart';

enum SfxClip {
  beep('sfx/beep.wav'),
  boom('sfx/boom.wav'),
  empty('sfx/empty.wav'),
  go('sfx/go.wav'),
  hit('sfx/hit.wav'),
  hurt('sfx/hurt.wav'),
  kill('sfx/kill.wav'),
  reload('sfx/reload.wav'),
  shoot('sfx/shoot.wav');

  const SfxClip(this.assetPath);
  final String assetPath;
}

class Sfx {
  Sfx._();

  static final Sfx instance = Sfx._();
  final List<AudioPlayer> _pool = [];
  int _cursor = 0;
  bool enabled = true;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    for (var i = 0; i < 6; i++) {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.stop);
      _pool.add(p);
    }
  }

  Future<void> play(SfxClip clip, {double volume = 0.8}) async {
    if (!enabled) return;
    try {
      if (!_ready) await init();
      if (_pool.isEmpty) return;
      final player = _pool[_cursor % _pool.length];
      _cursor++;
      await player.stop();
      await player.play(AssetSource(clip.assetPath), volume: volume);
    } catch (_) {
      // Ignore audio failures on headless/unsupported platforms.
    }
  }
}
