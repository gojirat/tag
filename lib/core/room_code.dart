import 'dart:math' as math;

class RoomCode {
  const RoomCode._();

  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ';

  static String generate([math.Random? rng]) {
    final r = rng ?? math.Random();
    return List.generate(4, (_) => _alphabet[r.nextInt(_alphabet.length)]).join();
  }

  static String normalize(String raw) =>
      raw.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');

  static bool isValid(String raw) => RegExp(r'^[A-Z]{4}$').hasMatch(normalize(raw));

  static String? validate(String raw) {
    final n = normalize(raw);
    if (n.length != 4) return 'Room code must be 4 letters.';
    return null;
  }
}
