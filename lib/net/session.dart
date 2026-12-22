import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/body_hit.dart';
import '../core/room_code.dart';
import '../game/rules.dart';

const int kDiscoveryPort = 47891;
const int kDefaultTcpPort = 47892;

class PlayerState {
  PlayerState({
    required this.id,
    required this.name,
    this.team = 0,
    this.hp = Rules.maxHp,
    this.kills = 0,
    this.deaths = 0,
    this.weaponId = 'cakmak',
    this.isHost = false,
  });

  final String id;
  final String name;
  int team;
  int hp;
  int kills;
  int deaths;
  String weaponId;
  final bool isHost;

  bool get alive => hp > 0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'team': team,
    'hp': hp,
    'kills': kills,
    'deaths': deaths,
    'weaponId': weaponId,
    'isHost': isHost,
  };

  factory PlayerState.fromJson(Map<String, dynamic> j) => PlayerState(
    id: j['id'] as String? ?? '',
    name: j['name'] as String? ?? 'AGENT',
    team: j['team'] as int? ?? 0,
    hp: j['hp'] as int? ?? Rules.maxHp,
    kills: j['kills'] as int? ?? 0,
    deaths: j['deaths'] as int? ?? 0,
    weaponId: j['weaponId'] as String? ?? 'cakmak',
    isHost: j['isHost'] as bool? ?? false,
  );
}

class RoomSnapshot {
  const RoomSnapshot({
    required this.code,
    required this.mode,
    required this.inMatch,
    required this.secondsLeft,
    required this.players,
    this.winnerName,
  });

  final String code;
  final GameMode mode;
  final bool inMatch;
  final int secondsLeft;
  final List<PlayerState> players;
  final String? winnerName;

  Map<String, dynamic> toJson() => {
    'code': code,
    'mode': mode.name,
    'inMatch': inMatch,
    'secondsLeft': secondsLeft,
    'players': players.map((p) => p.toJson()).toList(),
    'winnerName': winnerName,
  };

  factory RoomSnapshot.fromJson(Map<String, dynamic> j) => RoomSnapshot(
    code: j['code'] as String? ?? '----',
    mode: j['mode'] == 'teams' ? GameMode.teams : GameMode.ffa,
    inMatch: j['inMatch'] as bool? ?? false,
    secondsLeft: j['secondsLeft'] as int? ?? Rules.matchSeconds,
    players: ((j['players'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PlayerState.fromJson)
        .toList(),
    winnerName: j['winnerName'] as String?,
  );
}

class NetEvent {
  const NetEvent({
    required this.kind,
    this.message = '',
    this.targetId,
    this.attackerId,
  });

  final String kind; // hit | kill | flash | start | end | info
  final String message;
  final String? targetId;
  final String? attackerId;

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'message': message,
    'targetId': targetId,
    'attackerId': attackerId,
  };

  factory NetEvent.fromJson(Map<String, dynamic> j) => NetEvent(
    kind: j['kind'] as String? ?? 'info',
    message: j['message'] as String? ?? '',
    targetId: j['targetId'] as String?,
    attackerId: j['attackerId'] as String?,
  );
}

abstract class MatchSession extends ChangeNotifier {
  String get roomCode;
  String get selfId;
  bool get isHost;
  RoomSnapshot get snapshot;
  Stream<NetEvent> get events;

  void startMatch();
  void sendHit({required String targetId, required int baseDamage, required HitZone zone});
  void sendFlash();
  void backToLobby();
  void leave();
}

class HostSession extends MatchSession {
  HostSession._({
    required this.roomCode,
    required this.selfId,
    required PlayerState hostPlayer,
    required this._server,
    required this._beacon,
    this._mode = GameMode.ffa,
  }) {
    _players[selfId] = hostPlayer;
    _server.listen(_onClient);
    _beaconTimer = Timer.periodic(const Duration(milliseconds: 900), (_) => _broadcastBeacon());
    _broadcastBeacon();
  }

  static Future<HostSession> create({
    required String playerName,
    required String weaponId,
    GameMode mode = GameMode.ffa,
  }) async {
    final code = RoomCode.generate();
    final selfId = 'host_${DateTime.now().microsecondsSinceEpoch}';
    final server = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    final beacon = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    beacon.broadcastEnabled = true;

    return HostSession._(
      roomCode: code,
      selfId: selfId,
      mode: mode,
      hostPlayer: PlayerState(
        id: selfId,
        name: playerName,
        team: 0,
        weaponId: weaponId,
        isHost: true,
      ),
      server: server,
      beacon: beacon,
    );
  }

  @override
  final String roomCode;
  @override
  final String selfId;
  @override
  bool get isHost => true;

  final ServerSocket _server;
  final RawDatagramSocket _beacon;
  final GameMode _mode;
  final Map<String, PlayerState> _players = {};
  final Map<Socket, String> _socketIds = {};
  final _eventCtrl = StreamController<NetEvent>.broadcast();

  Timer? _beaconTimer;
  Timer? _matchTimer;
  bool _inMatch = false;
  int _secondsLeft = Rules.matchSeconds;
  String? _winnerName;
  bool _disposed = false;

  @override
  Stream<NetEvent> get events => _eventCtrl.stream;

  @override
  RoomSnapshot get snapshot => RoomSnapshot(
    code: roomCode,
    mode: _mode,
    inMatch: _inMatch,
    secondsLeft: _secondsLeft,
    players: _players.values.toList(),
    winnerName: _winnerName,
  );

  void _broadcastBeacon() {
    if (_disposed || _inMatch) return;
    final payload = utf8.encode(
      jsonEncode({'type': 'll_room', 'code': roomCode, 'port': _server.port}),
    );
    try {
      _beacon.send(payload, InternetAddress('255.255.255.255'), kDiscoveryPort);
    } catch (_) {}
  }

  void _onClient(Socket socket) {
    final buffer = StringBuffer();
    socket.listen(
      (chunk) {
        buffer.write(utf8.decode(chunk, allowMalformed: true));
        final text = buffer.toString();
        final lines = text.split('\n');
        buffer
          ..clear()
          ..write(lines.removeLast());
        for (final line in lines) {
          if (line.trim().isEmpty) continue;
          _onMessage(socket, line.trim());
        }
      },
      onDone: () => _drop(socket),
      onError: (_) => _drop(socket),
    );
  }

  void _onMessage(Socket socket, String raw) {
    try {
      final msg = jsonDecode(raw) as Map<String, dynamic>;
      final type = msg['type'] as String? ?? '';
      switch (type) {
        case 'join':
          if (_inMatch || _players.length >= Rules.maxPlayers) {
            _send(socket, {'type': 'error', 'message': 'Room is full or already playing.'});
            socket.close();
            return;
          }
          final id = msg['id'] as String? ?? 'p_${DateTime.now().microsecondsSinceEpoch}';
          final name = msg['name'] as String? ?? 'AGENT';
          final weaponId = msg['weaponId'] as String? ?? 'cakmak';
          final team = _mode == GameMode.teams ? _players.length % 2 : _players.length;
          _socketIds[socket] = id;
          _players[id] = PlayerState(
            id: id,
            name: name,
            team: team,
            weaponId: weaponId,
          );
          _sync();
        case 'hit':
          _hit(
            attackerId: msg['attackerId'] as String? ?? '',
            targetId: msg['targetId'] as String? ?? '',
            baseDamage: msg['baseDamage'] as int? ?? 20,
            zone: HitZone.values.firstWhere(
              (z) => z.name == msg['zone'],
              orElse: () => HitZone.body,
            ),
          );
        case 'flash':
          _flash(msg['attackerId'] as String? ?? '');
      }
    } catch (_) {}
  }

  void _drop(Socket socket) {
    final id = _socketIds.remove(socket);
    if (id != null) {
      _players.remove(id);
      _sync();
    }
  }

  void _send(Socket socket, Map<String, dynamic> msg) {
    try {
      socket.write('${jsonEncode(msg)}\n');
    } catch (_) {}
  }

  void _broadcast(Map<String, dynamic> msg) {
    final line = '${jsonEncode(msg)}\n';
    for (final s in List<Socket>.from(_socketIds.keys)) {
      try {
        s.write(line);
      } catch (_) {}
    }
  }

  void _sync() {
    if (_disposed) return;
    _broadcast({'type': 'state', 'state': snapshot.toJson()});
    notifyListeners();
  }

  void _emit(NetEvent ev) {
    if (_disposed) return;
    _eventCtrl.add(ev);
    _broadcast({'type': 'event', 'event': ev.toJson()});
  }

  @override
  void startMatch() {
    _inMatch = true;
    _secondsLeft = Rules.matchSeconds;
    _winnerName = null;
    for (final p in _players.values) {
      p.hp = Rules.maxHp;
      p.kills = 0;
      p.deaths = 0;
    }
    _matchTimer?.cancel();
    _matchTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed) return;
      _secondsLeft -= 1;
      if (_secondsLeft <= 0) {
        _finishMatch();
      } else {
        _sync();
      }
    });
    _emit(const NetEvent(kind: 'start', message: 'Take your spot! Frame your rival and fire.'));
    _sync();
  }

  void _finishMatch() {
    _matchTimer?.cancel();
    _inMatch = false;
    final sorted = _players.values.toList()..sort((a, b) => b.kills.compareTo(a.kills));
    _winnerName = sorted.isNotEmpty ? sorted.first.name : null;
    _emit(NetEvent(kind: 'end', message: _winnerName != null ? '$_winnerName WINS!' : 'MATCH OVER'));
    _sync();
  }

  @override
  void sendHit({required String targetId, required int baseDamage, required HitZone zone}) {
    _hit(attackerId: selfId, targetId: targetId, baseDamage: baseDamage, zone: zone);
  }

  void _hit({
    required String attackerId,
    required String targetId,
    required int baseDamage,
    required HitZone zone,
  }) {
    if (!_inMatch) return;
    final attacker = _players[attackerId];
    final target = _players[targetId];
    if (attacker == null || target == null || !target.alive) return;

    final res = applyHit(baseDamage: baseDamage, zone: zone, currentHp: target.hp);
    target.hp = (target.hp - res.damage).clamp(0, Rules.maxHp);

    if (res.eliminated) {
      attacker.kills += 1;
      target.deaths += 1;
      _emit(
        NetEvent(
          kind: 'kill',
          attackerId: attackerId,
          targetId: targetId,
          message: '${attacker.name} eliminated ${target.name}!',
        ),
      );
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (_disposed || !_inMatch) return;
        target.hp = Rules.maxHp;
        _sync();
      });
    } else {
      _emit(
        NetEvent(
          kind: 'hit',
          attackerId: attackerId,
          targetId: targetId,
          message: zone == HitZone.head ? 'HEAD! ${res.damage}' : '${res.damage}',
        ),
      );
    }
    _sync();
  }

  @override
  void sendFlash() => _flash(selfId);

  void _flash(String attackerId) {
    final attacker = _players[attackerId];
    _emit(
      NetEvent(
        kind: 'flash',
        attackerId: attackerId,
        message: '${attacker?.name ?? 'Rival'} flashed you!',
      ),
    );
  }

  @override
  void backToLobby() {
    _matchTimer?.cancel();
    _inMatch = false;
    _sync();
  }

  @override
  void leave() {
    if (_disposed) return;
    _disposed = true;
    _beaconTimer?.cancel();
    _matchTimer?.cancel();
    for (final s in _socketIds.keys) {
      s.destroy();
    }
    _socketIds.clear();
    _server.close();
    _beacon.close();
    _eventCtrl.close();
    dispose();
  }
}

class ClientSession extends MatchSession {
  ClientSession._({
    required this.roomCode,
    required this.selfId,
    required this._socket,
  }) : _snapshot = RoomSnapshot(
         code: roomCode,
         mode: GameMode.ffa,
         inMatch: false,
         secondsLeft: Rules.matchSeconds,
         players: const [],
       ) {
    final buffer = StringBuffer();
    _socket.listen(
      (chunk) {
        buffer.write(utf8.decode(chunk, allowMalformed: true));
        final text = buffer.toString();
        final lines = text.split('\n');
        buffer
          ..clear()
          ..write(lines.removeLast());
        for (final line in lines) {
          if (line.trim().isEmpty) continue;
          _onLine(line.trim());
        }
      },
      onDone: () {
        if (!_disposed) {
          _eventCtrl.add(const NetEvent(kind: 'info', message: 'Host left the room.'));
        }
      },
    );
  }

  static Future<ClientSession> join({
    required String code,
    required String playerName,
    required String weaponId,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final normalized = RoomCode.normalize(code);
    final udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, kDiscoveryPort);
    final found = Completer<(InternetAddress, int)>();
    final sub = udp.listen((ev) {
      if (ev != RawSocketEvent.read || found.isCompleted) return;
      final d = udp.receive();
      if (d == null) return;
      try {
        final msg = jsonDecode(utf8.decode(d.data)) as Map<String, dynamic>;
        if (msg['type'] == 'll_room' && msg['code'] == normalized) {
          found.complete((d.address, msg['port'] as int? ?? kDefaultTcpPort));
        }
      } catch (_) {}
    });

    (InternetAddress, int) target;
    try {
      target = await found.future.timeout(timeout);
    } on TimeoutException {
      throw StateError('Room not found. Same Wi-Fi?');
    } finally {
      await sub.cancel();
      udp.close();
    }

    final socket = await Socket.connect(target.$1, target.$2, timeout: const Duration(seconds: 4));
    final selfId = 'cli_${DateTime.now().microsecondsSinceEpoch}';
    final session = ClientSession._(roomCode: normalized, selfId: selfId, socket: socket);
    socket.write(
      '${jsonEncode({'type': 'join', 'id': selfId, 'name': playerName, 'weaponId': weaponId})}\n',
    );
    return session;
  }

  @override
  final String roomCode;
  @override
  final String selfId;
  @override
  bool get isHost => false;

  final Socket _socket;
  RoomSnapshot _snapshot;
  final _eventCtrl = StreamController<NetEvent>.broadcast();
  bool _disposed = false;

  @override
  RoomSnapshot get snapshot => _snapshot;
  @override
  Stream<NetEvent> get events => _eventCtrl.stream;

  void _onLine(String line) {
    try {
      final msg = jsonDecode(line) as Map<String, dynamic>;
      switch (msg['type']) {
        case 'state':
          _snapshot = RoomSnapshot.fromJson(msg['state'] as Map<String, dynamic>);
          notifyListeners();
        case 'event':
          _eventCtrl.add(NetEvent.fromJson(msg['event'] as Map<String, dynamic>));
        case 'error':
          _eventCtrl.add(NetEvent(kind: 'info', message: msg['message'] as String? ?? 'Error'));
      }
    } catch (_) {}
  }

  @override
  void startMatch() {}

  @override
  void sendHit({required String targetId, required int baseDamage, required HitZone zone}) {
    _socket.write(
      '${jsonEncode({'type': 'hit', 'attackerId': selfId, 'targetId': targetId, 'baseDamage': baseDamage, 'zone': zone.name})}\n',
    );
  }

  @override
  void sendFlash() {
    _socket.write('${jsonEncode({'type': 'flash', 'attackerId': selfId})}\n');
  }

  @override
  void backToLobby() {}

  @override
  void leave() {
    if (_disposed) return;
    _disposed = true;
    _socket.destroy();
    _eventCtrl.close();
    dispose();
  }
}
