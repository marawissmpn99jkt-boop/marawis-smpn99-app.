import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ObbyArenaPanel extends StatefulWidget {
  const ObbyArenaPanel({super.key, required this.roomId, required this.userId, required this.players, required this.isHost, required this.onFinish, this.startedAt});
  final String roomId, userId;
  final List<Map<String, dynamic>> players;
  final bool isHost;
  final Future<void> Function() onFinish;
  final String? startedAt;
  @override State<ObbyArenaPanel> createState() => _ObbyArenaPanelState();
}

class _ObbyArenaPanelState extends State<ObbyArenaPanel> {
  final SupabaseClient _db = Supabase.instance.client;
  Timer? _motion;
  DateTime? _jumpUntil;
  DateTime _lastSync = DateTime.fromMillisecondsSinceEpoch(0);
  double _progress = 0, _checkpoint = 0;
  int _lane = 1;
  bool _finished = false, _syncing = false;
  final Set<int> _cleared = <int>{};
  static const List<_ObbyObstacle> _obstacles = [
    _ObbyObstacle(.13, 1, 'BLOCK'), _ObbyObstacle(.25, 0, 'GATE'),
    _ObbyObstacle(.38, 2, 'BAR'), _ObbyObstacle(.51, 1, 'BLOCK'),
    _ObbyObstacle(.64, 0, 'GATE'), _ObbyObstacle(.77, 2, 'BAR'),
    _ObbyObstacle(.89, 1, 'BLOCK'),
  ];
  DateTime get _startTime => DateTime.tryParse(widget.startedAt ?? '')?.toLocal() ?? DateTime.now();
  int get _elapsed => DateTime.now().difference(_startTime).inSeconds.clamp(0, 120).toInt();
  Map<String, dynamic>? get _myPlayer {
    for (final p in widget.players) { if (p['user_id']?.toString() == widget.userId) return p; }
    return null;
  }

  @override void initState() {
    super.initState();
    final mine = _myPlayer;
    _progress = (mine?['obby_progress'] as num?)?.toDouble() ?? 0;
    _lane = ((mine?['obby_lane'] as num?)?.toInt() ?? 1).clamp(0, 2).toInt();
    _checkpoint = (mine?['obby_checkpoint'] as num?)?.toDouble() ?? 0;
    _finished = mine?['obby_finished_at'] != null;
    _lastSync = DateTime.now();
    _motion = Timer.periodic(const Duration(milliseconds: 50), (_) => _tick());
  }

  @override void dispose() { _motion?.cancel(); super.dispose(); }

  void _tick() {
    if (!mounted || _finished) return;
    final now = DateTime.now();
    final jumping = _jumpUntil != null && now.isBefore(_jumpUntil!);
    var next = (_progress + .00105).clamp(0.0, 1.0).toDouble();
    for (var i = 0; i < _obstacles.length; i++) {
      final obstacle = _obstacles[i];
      if (_cleared.contains(i) || next < obstacle.at) continue;
      if (_lane == obstacle.lane && !jumping) {
        next = math.max(_checkpoint, obstacle.at - .055).toDouble();
        _lane = 1;
        _jumpUntil = null;
        _showMessage('Oops! Coba lompat atau pindah jalur. Kamu kembali ke checkpoint.');
        break;
      }
      _cleared.add(i);
      if ((i + 1) % 2 == 0) _checkpoint = math.min(.94, obstacle.at + .035).toDouble();
    }
    setState(() {
      _progress = next;
      if (_progress >= 1 && !_finished) _finished = true;
    });
    if (_finished) {
      _motion?.cancel();
      _syncPosition(finished: true);
    } else if (now.difference(_lastSync).inMilliseconds >= 700) {
      _lastSync = now;
      _syncPosition();
    }
  }

  void _showMessage(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value), duration: const Duration(milliseconds: 1400), behavior: SnackBarBehavior.floating));
  }
  void _moveLane(int delta) { if (!_finished) setState(() => _lane = (_lane + delta).clamp(0, 2).toInt()); }
  void _jump() { if (!_finished) setState(() => _jumpUntil = DateTime.now().add(const Duration(milliseconds: 950))); }

  Future<void> _syncPosition({bool finished = false}) async {
    if (_syncing) return;
    _syncing = true;
    final finishedAt = finished ? DateTime.now().toUtc().toIso8601String() : null;
    final points = finished ? math.max(100, 1000 - (_elapsed * 5)) : (_progress * 500).round();
    try {
      await _db.from('multiplayer_players').update({
        'obby_progress': _progress, 'obby_lane': _lane, 'obby_checkpoint': _checkpoint,
        'obby_finished_at': finishedAt, 'score': points,
      }).eq('room_id', widget.roomId).eq('user_id', widget.userId);
    } catch (_) {
      if (finished && mounted) _showMessage('Hasil belum tersimpan. Periksa koneksi lalu coba lagi.');
    } finally { _syncing = false; }
  }

  List<Map<String, dynamic>> get _ranking {
    final copy = widget.players.map((p) => Map<String, dynamic>.from(p)).toList();
    copy.sort((a, b) {
      final ad = a['obby_finished_at'] != null, bd = b['obby_finished_at'] != null;
      if (ad != bd) return ad ? -1 : 1;
      return ((b['obby_progress'] as num?)?.toDouble() ?? 0).compareTo((a['obby_progress'] as num?)?.toDouble() ?? 0);
    });
    return copy;
  }

  @override Widget build(BuildContext context) {
    final jumping = _jumpUntil != null && DateTime.now().isBefore(_jumpUntil!);
    final ranking = _ranking;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0D746C), Color(0xFF174A76), Color(0xFF34245F)]),
            borderRadius: BorderRadius.circular(23),
            boxShadow: const [BoxShadow(color: Color(0x4421B7A4), blurRadius: 18, offset: Offset(0, 8))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.sports_esports_rounded, color: Color(0xFFFFD166), size: 21), const SizedBox(width: 8),
              const Expanded(child: Text('MARAWIS OBBY ARENA', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.1))),
              _pill(_finished ? 'FINISHED' : 'LIVE'),
            ]),
            const SizedBox(height: 13),
            Text(_finished ? 'FINISH LINE!' : 'RUN. JUMP.\nREACH THE TOP!', style: const TextStyle(color: Colors.white, fontSize: 27, height: 1.03, fontWeight: FontWeight.w900, letterSpacing: -.4)),
            const SizedBox(height: 8),
            Text(_finished ? 'Keren! Catatan waktumu ${_elapsed}s.' : 'Hindari rintangan, cari jalur aman, dan jadilah yang pertama sampai finis.', style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.45)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _stat('PROGRESS', '${(_progress * 100).round()}%')), const SizedBox(width: 9),
              Expanded(child: _stat('WAKTU', '${_elapsed}s')), const SizedBox(width: 9),
              Expanded(child: _stat('CHECKPOINT', '${(_checkpoint * 100).round()}%')),
            ]),
            const SizedBox(height: 13),
            ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: _progress, minHeight: 8, backgroundColor: Colors.white24, color: const Color(0xFFFFD166))),
          ]),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
          decoration: BoxDecoration(color: const Color(0xFF17243C), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF395779))),
          child: Column(children: [
            Row(children: [
              const Expanded(child: Text('OBSTACLE COURSE • STAGE 01', style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.1))),
              Text('LANE ${_lane + 1}', style: const TextStyle(color: Color(0xFFFFD166), fontSize: 10, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 8),
            SizedBox(height: 300, width: double.infinity, child: CustomPaint(
              painter: _ObbyTrackPainter(progress: _progress, lane: _lane, players: widget.players, userId: widget.userId, obstacles: _obstacles, jumping: jumping),
              child: const SizedBox.expand(),
            )),
            const SizedBox(height: 5),
            const Text('JALUR KIRI  •  TENGAH  •  KANAN', style: TextStyle(color: Colors.white38, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1)),
          ]),
        ),
        const SizedBox(height: 13),
        if (!_finished) ...[
          const Text('GAME CONTROLS', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: _control(Icons.chevron_left_rounded, 'KIRI', () => _moveLane(-1))),
            const SizedBox(width: 8),
            Expanded(child: _control(Icons.keyboard_double_arrow_up_rounded, jumping ? 'JUMP!' : 'JUMP', _jump, primary: true)),
            const SizedBox(width: 8),
            Expanded(child: _control(Icons.chevron_right_rounded, 'KANAN', () => _moveLane(1))),
          ]),
          const SizedBox(height: 8),
          const Text('Pindah jalur untuk menghindari balok. Tekan JUMP sebelum melewati rintangan.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 10, height: 1.4)),
        ] else Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: const Color(0xFF145C4B), borderRadius: BorderRadius.circular(15)),
          child: const Row(children: [
            Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD166)), SizedBox(width: 9),
            Expanded(child: Text('Finish tercatat. Lihat posisi kamu di leaderboard room.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11))),
          ]),
        ),
        const SizedBox(height: 17),
        Row(children: [
          const Expanded(child: Text('LIVE RACE LEADERBOARD', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: .7))),
          Text('${ranking.where((p) => p['obby_finished_at'] != null).length}/${ranking.length} FINISHED', style: const TextStyle(color: Color(0xFF70E2B2), fontSize: 9, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 9),
        for (var i = 0; i < ranking.length; i++) _rankRow(ranking[i], i),
        if (widget.isHost) Padding(
          padding: const EdgeInsets.only(top: 14),
          child: SizedBox(height: 48, child: OutlinedButton.icon(
            onPressed: widget.onFinish, icon: const Icon(Icons.flag_rounded), label: const Text('AKHIRI PERTANDINGAN'),
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFFFD166), side: const BorderSide(color: Color(0x66FFD166)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          )),
        ),
      ]),
    );
  }

  Widget _pill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(color: const Color(0xFF70E2B2).withOpacity(.15), borderRadius: BorderRadius.circular(30), border: Border.all(color: const Color(0xFF70E2B2).withOpacity(.4))),
    child: Text(label, style: const TextStyle(color: Color(0xFF9AF0C7), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .8)),
  );
  Widget _stat(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
    decoration: BoxDecoration(color: Colors.black.withOpacity(.17), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white60, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .7)),
      const SizedBox(height: 3), Text(value, style: const TextStyle(color: Color(0xFFFFD166), fontSize: 15, fontWeight: FontWeight.w900)),
    ]),
  );
  Widget _control(IconData icon, String label, VoidCallback action, {bool primary = false}) => SizedBox(
    height: 66,
    child: ElevatedButton(
      onPressed: action,
      style: ElevatedButton.styleFrom(
        backgroundColor: primary ? const Color(0xFFFFD166) : const Color(0xFF263B5C),
        foregroundColor: primary ? const Color(0xFF1D2944) : Colors.white, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: primary ? const Color(0xFFFFE4A0) : const Color(0xFF486386))),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 25), const SizedBox(height: 2), Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .7)),
      ]),
    ),
  );
  Widget _rankRow(Map<String, dynamic> player, int index) {
    final id = player['user_id']?.toString() ?? '';
    final progress = (player['obby_progress'] as num?)?.toDouble() ?? 0;
    final done = player['obby_finished_at'] != null;
    final mine = id == widget.userId;
    final name = (player['display_name'] ?? 'Pemain').toString();
    final points = (player['score'] as num?)?.toInt() ?? (progress * 500).round();
    return Container(
      margin: const EdgeInsets.only(bottom: 7), padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(color: mine ? const Color(0xFF234A59) : Colors.white.withOpacity(.055), borderRadius: BorderRadius.circular(13), border: Border.all(color: mine ? const Color(0xFF58C9B0) : Colors.white.withOpacity(.07))),
      child: Row(children: [
        SizedBox(width: 23, child: Text('${index + 1}', style: TextStyle(color: index == 0 ? const Color(0xFFFFD166) : Colors.white54, fontWeight: FontWeight.w900))),
        CircleAvatar(radius: 14, backgroundColor: done ? const Color(0xFFFFD166) : const Color(0xFF6377B4), child: Icon(done ? Icons.flag_rounded : Icons.person_rounded, color: const Color(0xFF1C2944), size: 15)),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$name${mine ? ' • KAMU' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: progress, minHeight: 4, backgroundColor: Colors.white12, color: done ? const Color(0xFFFFD166) : const Color(0xFF70E2B2))),
        ])),
        const SizedBox(width: 9), Text(done ? '$points PTS' : '${(progress * 100).round()}%', style: const TextStyle(color: Color(0xFFFFD166), fontSize: 9, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}

class _ObbyObstacle {
  const _ObbyObstacle(this.at, this.lane, this.kind);
  final double at;
  final int lane;
  final String kind;
}

class _ObbyTrackPainter extends CustomPainter {
  const _ObbyTrackPainter({required this.progress, required this.lane, required this.players, required this.userId, required this.obstacles, required this.jumping});
  final double progress;
  final int lane;
  final List<Map<String, dynamic>> players;
  final String userId;
  final List<_ObbyObstacle> obstacles;
  final bool jumping;

  double _roadY(double p, double h) => h * (.86 - p * .72);
  double _laneX(int laneIndex, double p, double w) => w * .5 + (laneIndex - 1) * w * (.105 + p * .055);

  @override void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final road = Path()..moveTo(w * .34, h * .04)..lineTo(w * .66, h * .04)..lineTo(w * .96, h * .98)..lineTo(w * .04, h * .98)..close();
    canvas.drawPath(road, Paint()..shader = const LinearGradient(colors: [Color(0xFF53677F), Color(0xFF263B5B), Color(0xFF1B2B48)]).createShader(Offset.zero & size));
    canvas.drawPath(road, Paint()..color = const Color(0xFF9BC4D8)..style = PaintingStyle.stroke..strokeWidth = 2);
    for (var i = 0; i < 4; i++) {
      final topX = w * (.34 + i * .1067), bottomX = w * (.04 + i * .3067);
      canvas.drawLine(Offset(topX, h * .04), Offset(bottomX, h * .98), Paint()..color = Colors.white.withOpacity(i == 0 || i == 3 ? .24 : .18)..strokeWidth = 1.2);
    }
    for (final obstacle in obstacles) {
      final y = _roadY(obstacle.at, h), x = _laneX(obstacle.lane, obstacle.at, w);
      final rect = Rect.fromCenter(center: Offset(x, y), width: w * .13 * (.55 + obstacle.at * .55), height: 12 * (.55 + obstacle.at * .55));
      final block = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(block.shift(const Offset(0, 4)), Paint()..color = Colors.black.withOpacity(.35));
      canvas.drawRRect(block, Paint()..color = obstacle.kind == 'GATE' ? const Color(0xFFFF6B6B) : const Color(0xFFFFB547));
      canvas.drawRRect(block, Paint()..color = Colors.white.withOpacity(.35)..style = PaintingStyle.stroke..strokeWidth = 1);
    }
    for (final p in players) {
      if (p['user_id']?.toString() == userId) continue;
      final op = (p['obby_progress'] as num?)?.toDouble() ?? 0;
      final ol = ((p['obby_lane'] as num?)?.toInt() ?? 1).clamp(0, 2).toInt();
      final point = Offset(_laneX(ol, op, w), _roadY(op, h));
      canvas.drawCircle(point, 7, Paint()..color = const Color(0xFF8E9BFF));
      canvas.drawCircle(point, 7, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.4);
    }
    final playerPoint = Offset(_laneX(lane, progress, w), _roadY(progress, h));
    final avatarY = jumping ? playerPoint.dy - 17 : playerPoint.dy;
    canvas.drawOval(Rect.fromCenter(center: Offset(playerPoint.dx, playerPoint.dy + 10), width: 25, height: 8), Paint()..color = Colors.black.withOpacity(.35));
    canvas.drawCircle(Offset(playerPoint.dx, avatarY), jumping ? 15 : 12, Paint()..color = const Color(0xFFFFD166));
    canvas.drawCircle(Offset(playerPoint.dx, avatarY), jumping ? 15 : 12, Paint()..color = const Color(0xFF402B4B)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawCircle(Offset(playerPoint.dx, avatarY), 4, Paint()..color = const Color(0xFF402B4B));
    final label = TextPainter(text: const TextSpan(text: 'YOU', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900)), textDirection: TextDirection.ltr)..layout();
    label.paint(canvas, Offset(playerPoint.dx - label.width / 2, avatarY - 27));
    final finishY = _roadY(1, h);
    canvas.drawLine(Offset(w * .12, finishY), Offset(w * .88, finishY), Paint()..color = const Color(0xFFFFD166)..strokeWidth = 3);
    final flag = TextPainter(text: const TextSpan(text: 'FINISH', style: TextStyle(color: Color(0xFFFFD166), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)), textDirection: TextDirection.ltr)..layout();
    flag.paint(canvas, Offset(w * .5 - flag.width / 2, finishY - 18));
  }
  @override bool shouldRepaint(covariant _ObbyTrackPainter oldDelegate) => true;
}
