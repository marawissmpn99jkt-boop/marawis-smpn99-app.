import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:math';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LiveQuizScreen extends StatefulWidget {
  const LiveQuizScreen({super.key, required this.role});
  final String role;

  @override
  State<LiveQuizScreen> createState() => _LiveQuizScreenState();
}

class _LiveQuizScreenState extends State<LiveQuizScreen> {
  final SupabaseClient db = Supabase.instance.client;
  final pinController = TextEditingController();
  final nameController = TextEditingController();
  bool get isAdmin => widget.role == 'pengurus' || widget.role == 'pembina';
  bool busy = false;
  List<Map<String, dynamic>> quizzes = [];
  Map<String, dynamic>? session;
  List<Map<String, dynamic>> players = [];
  List<Map<String, dynamic>> questions = [];
  RealtimeChannel? channel;
  Timer? clock;
  int remaining = 20;
  bool answered = false;
  String? feedback;
  String? selectedQuizTitle;

  @override
  void initState() {
    super.initState();
    nameController.text = (db.auth.currentUser?.userMetadata?['full_name'] ?? '').toString();
    if (isAdmin) _loadQuizzes();
  }

  @override
  void dispose() {
    clock?.cancel();
    if (channel != null) db.removeChannel(channel!);
    pinController.dispose();
    nameController.dispose();
    super.dispose();
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _loadQuizzes() async {
    try {
      final rows = await db.from('marawis_quizzes')
          .select('id,title,description,published')
          .eq('published', true)
          .order('created_at', ascending: false);
      if (mounted) setState(() => quizzes = List<Map<String, dynamic>>.from(rows));
    } catch (e) {
      _message('Gagal memuat daftar Quiz: $e');
    }
  }

  String _newPin() {
    final random = Random.secure();
    return List.generate(6, (_) => random.nextInt(10)).join();
  }

  Future<void> _createRoom(Map<String, dynamic> quiz) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final qs = List<Map<String, dynamic>>.from(await db
          .from('marawis_quiz_questions')
          .select('id,question_text,options,sort_order,question_type')
          .eq('quiz_id', quiz['id'])
          .eq('question_type', 'mcq')
          .order('sort_order'));
      if (qs.isEmpty) throw Exception('Quiz ini belum memiliki soal pilihan ganda.');
      final pin = _newPin();
      final row = await db.from('marawis_live_quiz_sessions').insert({
        'quiz_id': quiz['id'],
        'pin': pin,
        'host_id': db.auth.currentUser!.id,
        'status': 'lobby',
        'question_duration_seconds': 20,
      }).select().single();
      if (!mounted) return;
      setState(() {
        session = Map<String, dynamic>.from(row);
        questions = qs;
        selectedQuizTitle = quiz['title'].toString();
        answered = false;
        feedback = null;
      });
      await _watchRoom();
    } catch (e) {
      _message('Gagal membuat ruang: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _joinRoom() async {
    if (busy) return;
    final pin = pinController.text.trim();
    final name = nameController.text.trim();
    if (pin.length != 6 || name.isEmpty) {
      _message('Masukkan kode 6 digit dan nama pemain.');
      return;
    }
    setState(() => busy = true);
    try {
      final response = await db.rpc('join_marawis_live_quiz', params: {
        'p_pin': pin,
        'p_display_name': name,
      });
      final row = (response as List).first as Map;
      final sid = row['session_id'].toString();
      final live = await db.from('marawis_live_quiz_sessions').select().eq('id', sid).single();
      final qs = List<Map<String, dynamic>>.from(await db
          .from('marawis_quiz_questions')
          .select('id,question_text,options,sort_order,question_type')
          .eq('quiz_id', row['quiz_id'])
          .eq('question_type', 'mcq')
          .order('sort_order'));
      if (!mounted) return;
      setState(() {
        session = Map<String, dynamic>.from(live);
        questions = qs;
        selectedQuizTitle = row['quiz_title'].toString();
        answered = false;
        feedback = null;
      });
      await _watchRoom();
    } catch (e) {
      _message('Tidak bisa bergabung: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _watchRoom() async {
    final current = session;
    if (current == null) return;
    if (channel != null) await db.removeChannel(channel!);
    channel = db.channel('live-quiz-${current['id']}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'marawis_live_quiz_sessions',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: current['id']),
        callback: (_) => _refreshRoom(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'marawis_live_quiz_players',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'session_id', value: current['id']),
        callback: (_) => _refreshPlayers(),
      )
      ..subscribe();
    await _refreshRoom();
    await _refreshPlayers();
    _startClock();
  }

  Future<void> _refreshRoom() async {
    final id = session?['id'];
    if (id == null) return;
    try {
      final row = await db.from('marawis_live_quiz_sessions').select().eq('id', id).single();
      if (!mounted) return;
      final previousStatus = session?['status'];
      setState(() {
        session = Map<String, dynamic>.from(row);
        if (previousStatus != row['status']) {
          answered = false;
          feedback = null;
        }
      });
      _startClock();
    } catch (_) {}
  }

  Future<void> _refreshPlayers() async {
    final id = session?['id'];
    if (id == null) return;
    try {
      final rows = await db.from('marawis_live_quiz_players')
          .select('display_name,score,joined_at')
          .eq('session_id', id)
          .order('score', ascending: false);
      if (mounted) setState(() => players = List<Map<String, dynamic>>.from(rows));
    } catch (_) {}
  }

  void _startClock() {
    clock?.cancel();
    final current = session;
    if (current == null || current['status'] != 'question') return;
    final started = DateTime.tryParse(current['question_started_at']?.toString() ?? '');
    final duration = (current['question_duration_seconds'] as num?)?.toInt() ?? 20;
    if (started == null) {
      remaining = duration;
    } else {
      remaining = max(0, duration - DateTime.now().difference(started.toLocal()).inSeconds);
    }
    if (mounted) setState(() {});
    clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final nowStarted = DateTime.tryParse(session?['question_started_at']?.toString() ?? '');
      final nowDuration = (session?['question_duration_seconds'] as num?)?.toInt() ?? 20;
      final left = nowStarted == null ? 0 : max(0, nowDuration - DateTime.now().difference(nowStarted.toLocal()).inSeconds);
      setState(() => remaining = left);
    });
  }

  bool get _host => session?['host_id'] == db.auth.currentUser?.id;
  Map<String, dynamic>? get _currentQuestion {
    final index = (session?['current_question_index'] as num?)?.toInt() ?? -1;
    if (index < 0 || index >= questions.length) return null;
    return questions[index];
  }

  Future<void> _startGame() async {
    if (!_host || session == null) return;
    try {
      await db.from('marawis_live_quiz_sessions').update({
        'status': 'question',
        'current_question_index': 0,
        'question_started_at': DateTime.now().toUtc().toIso8601String(),
        'revealed_correct_index': null,
      }).eq('id', session!['id']);
      await _refreshRoom();
    } catch (e) { _message('Gagal memulai permainan: $e'); }
  }

  Future<void> _revealAnswer() async {
    if (!_host || session == null || _currentQuestion == null) return;
    try {
      final answer = await db.from('marawis_quiz_answers')
          .select('correct_index')
          .eq('question_id', _currentQuestion!['id'])
          .single();
      await db.from('marawis_live_quiz_sessions').update({
        'status': 'reveal',
        'revealed_correct_index': answer['correct_index'],
      }).eq('id', session!['id']);
      await _refreshRoom();
    } catch (e) { _message('Gagal menampilkan jawaban: $e'); }
  }

  Future<void> _nextQuestion() async {
    if (!_host || session == null) return;
    final index = (session!['current_question_index'] as num).toInt();
    if (index + 1 >= questions.length) {
      await db.from('marawis_live_quiz_sessions').update({
        'status': 'finished',
        'ended_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', session!['id']);
    } else {
      await db.from('marawis_live_quiz_sessions').update({
        'status': 'question',
        'current_question_index': index + 1,
        'question_started_at': DateTime.now().toUtc().toIso8601String(),
        'revealed_correct_index': null,
      }).eq('id', session!['id']);
    }
    await _refreshRoom();
  }

  Future<void> _submitAnswer(int selected) async {
    if (answered || session == null || _currentQuestion == null) return;
    setState(() { answered = true; feedback = 'Jawaban terkirim! Tunggu hasil dari host.'; });
    try {
      final result = await db.rpc('submit_marawis_live_answer', params: {
        'p_session_id': session!['id'],
        'p_question_id': _currentQuestion!['id'],
        'p_selected_index': selected,
      });
      final row = (result as List).first as Map;
      if (mounted) setState(() => feedback = (row['correct'] == true ? 'Benar!' : 'Belum tepat.') + ' +' + row['points_awarded'].toString() + ' poin');
      await _refreshPlayers();
    } catch (e) {
      if (mounted) setState(() { answered = false; feedback = null; });
      _message('Jawaban tidak terkirim: $e');
    }
  }


  Future<void> _exportLeaderboard() async {
    try {
      final rows = <List<dynamic>>[['Peringkat','Nama Pemain','Skor','Kode Permainan']];
      for (var i = 0; i < players.length; i++) {
        rows.add([i + 1, players[i]['display_name'] ?? '', players[i]['score'] ?? 0, session?['pin'] ?? '']);
      }
      final csv = const ListToCsvConverter().convert(rows);
      await FilePicker.platform.saveFile(
        fileName: 'marawis-live-quiz-${session?['pin'] ?? 'hasil'}.csv',
        bytes: Uint8List.fromList(utf8.encode(csv)),
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      _message('Leaderboard berhasil diekspor ke CSV.');
    } catch (e) { _message('Gagal ekspor leaderboard: $e'); }
  }

  Future<void> _leaveRoom() async {
    clock?.cancel();
    if (channel != null) {
      await db.removeChannel(channel!);
      channel = null;
    }
    if (!mounted) return;
    setState(() {
      session = null;
      players = [];
      questions = [];
      answered = false;
      feedback = null;
    });
  }

  Widget _playerList() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        const Expanded(child: Text('PEMAIN DI RUANGAN', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 11))),
        Text('${players.length} pemain', style: const TextStyle(color: Color(0xFF71847B), fontSize: 12)),
      ]),
      const SizedBox(height: 8),
      if (players.isEmpty) const Text('Belum ada pemain. Bagikan kode ruang untuk mulai.'),
      for (var i = 0; i < players.length; i++)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE7F4EF),
            child: Text('${i + 1}', style: const TextStyle(color: Color(0xFF167D68), fontWeight: FontWeight.w900)),
          ),
          title: Text(players[i]['display_name'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: Text('${players[i]['score']} pts', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF167D68))),
        ),
    ],
  );

  Future<void> _editJoinField({required bool isPin}) async {
    final controller = isPin ? pinController : nameController;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(isPin ? 'Kode permainan' : 'Nama pemain', style: const TextStyle(color: Color(0xFF173F36), fontWeight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: isPin ? TextInputType.number : TextInputType.text,
          maxLength: isPin ? 6 : 32,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => Navigator.pop(dialogContext, 'save'),
          decoration: InputDecoration(
            hintText: isPin ? 'Masukkan 6 digit kode' : 'Masukkan nama yang terlihat pemain lain',
            filled: true,
            fillColor: const Color(0xFFF2F7F4),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            counterStyle: const TextStyle(color: Color(0xFF71847B)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('BATAL')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, 'save'), child: const Text('SIMPAN')),
        ],
      ),
    );
    if (result == 'save' && mounted) setState(() {});
  }

  Widget _joinEntryTile({required bool isPin}) {
    final value = isPin ? pinController.text.trim() : nameController.text.trim();
    final hasValue = value.isNotEmpty;
    return Material(
      color: const Color(0xFFF4F8F5),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _editJoinField(isPin: isPin),
        child: Container(
          constraints: const BoxConstraints(minHeight: 70),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFDCE8E1)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: const Color(0xFFE1F2EA), borderRadius: BorderRadius.circular(13)),
                child: Icon(isPin ? Icons.pin_rounded : Icons.person_outline_rounded, color: const Color(0xFF167D68)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(isPin ? 'KODE PERMAINAN' : 'NAMA PEMAIN', style: const TextStyle(fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w900, color: Color(0xFF71847B))),
                    const SizedBox(height: 4),
                    Text(
                      hasValue ? value : (isPin ? 'Ketuk untuk masukkan 6 digit kode' : 'Ketuk untuk tulis nama kamu'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: hasValue ? const Color(0xFF173F36) : const Color(0xFF87968F)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.edit_rounded, size: 18, color: Color(0xFF167D68)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _home() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF176F5D), Color(0xFF269C80)]),
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [BoxShadow(color: Color(0x24176F5D), blurRadius: 20, offset: Offset(0, 9))],
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('MARAWIS LIVE QUIZ', style: TextStyle(color: Color(0xFFD4F4E8), letterSpacing: 1.7, fontSize: 10, fontWeight: FontWeight.w900)),
          SizedBox(height: 10),
          Text('Belajar bareng,\\nadu cepat dan tepat.', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, height: 1.12)),
          SizedBox(height: 9),
          Text('Masuk dengan kode permainan, jawab langsung, dan lihat papan peringkat secara real-time.', style: TextStyle(color: Color(0xFFE8FFF5), height: 1.45)),
        ]),
      ),
      const SizedBox(height: 22),
      if (isAdmin) ...[
        const Text('HOST PERMAINAN', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1, fontSize: 11, color: Color(0xFF24483D))),
        const SizedBox(height: 10),
        if (quizzes.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: const Text('Belum ada Quiz yang dipublikasikan. Buat dan publikasikan Quiz terlebih dahulu.'),
          ),
        for (final quiz in quizzes)
          Container(
            margin: const EdgeInsets.only(bottom: 9),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE1ECE6)), boxShadow: const [BoxShadow(color: Color(0x0A173F36), blurRadius: 10, offset: Offset(0, 3))]),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: const CircleAvatar(radius: 23, backgroundColor: Color(0xFFE7F4EF), child: Icon(Icons.play_arrow_rounded, color: Color(0xFF167D68), size: 27)),
              title: Text(quiz['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF173F36))),
              subtitle: Text((quiz['description'] ?? 'Quiz Marawis').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF167D68)),
              onTap: busy ? null : () => _createRoom(quiz),
            ),
          ),
        const SizedBox(height: 8),
        const Divider(color: Color(0xFFDCE8E1), height: 24),
      ],
      const Text('GABUNG PERMAINAN', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1, fontSize: 11, color: Color(0xFF24483D))),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE1ECE6)),
          boxShadow: const [BoxShadow(color: Color(0x10173F36), blurRadius: 16, offset: Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Masuk ke permainan temanmu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF193B30))),
            const SizedBox(height: 5),
            const Text('Isi kode dari host dan nama yang ingin ditampilkan.', style: TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF71847B))),
            const SizedBox(height: 16),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Kode permainan',
                hintText: 'Masukkan 6 digit kode dari host',
                prefixIcon: const Icon(Icons.pin_rounded, color: Color(0xFF167D68)),
                counterText: '',
                filled: true,
                fillColor: const Color(0xFFF4F8F5),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFDCE8E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFDCE8E1))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF167D68), width: 1.6)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              keyboardType: TextInputType.name,
              textCapitalization: TextCapitalization.words,
              maxLength: 32,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _joinRoom(),
              decoration: InputDecoration(
                labelText: 'Nama pemain',
                hintText: 'Nama yang akan terlihat pemain lain',
                prefixIcon: const Icon(Icons.person_outline_rounded, color: Color(0xFF167D68)),
                counterText: '',
                filled: true,
                fillColor: const Color(0xFFF4F8F5),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFDCE8E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFDCE8E1))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF167D68), width: 1.6)),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF167D68), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: busy ? null : () {
                  FocusScope.of(context).unfocus();
                  _joinRoom();
                },
                icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.login_rounded),
                label: Text(busy ? 'MENGHUBUNGKAN...' : 'GABUNG SEKARANG', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      const Center(child: Text('MARAWIS SMPN 99 • PLAY & LEARN', style: TextStyle(fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: Color(0xFF91A39A)))),
    ],
  );

  Widget _room() {
    final current = session!;
    final status = current['status'].toString();
    final question = _currentQuestion;
    final isFinished = status == 'finished';
    final isLobby = status == 'lobby';
    final isReveal = status == 'reveal';
    final options = question == null ? <String>[] : List<String>.from(question['options'] as List);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(children: [
          IconButton(onPressed: _leaveRoom, icon: const Icon(Icons.close_rounded)),
          const Expanded(child: Text('MARAWIS LIVE QUIZ', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
          Text(_host ? 'HOST' : 'PEMAIN', style: const TextStyle(color: Color(0xFF167D68), fontWeight: FontWeight.w900, fontSize: 11)),
        ]),
        if (isLobby) ...[
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF176F5D), Color(0xFF269C80)]), borderRadius: BorderRadius.circular(24)),
            child: Column(children: [
              const Text('KODE PERMAINAN', style: TextStyle(color: Colors.white70, letterSpacing: 2, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              SelectableText(current['pin'].toString(), style: const TextStyle(color: Colors.white, fontSize: 42, letterSpacing: 8, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(selectedQuizTitle ?? 'Menunggu pemain bergabung', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 22),
          _playerList(),
          if (_host) ...[
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: players.isEmpty ? null : _startGame, icon: const Icon(Icons.rocket_launch_rounded), label: const Text('MULAI PERMAINAN'))),
          ] else const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())),
        ] else if (isFinished) ...[
          const SizedBox(height: 30),
          const Icon(Icons.emoji_events_rounded, size: 64, color: Color(0xFFD49B35)),
          const Center(child: Text('PERMAINAN SELESAI!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900))),
          const SizedBox(height: 18),
          _playerList(),
          const SizedBox(height: 18),
          if (_host) SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: _exportLeaderboard, icon: const Icon(Icons.download_rounded), label: const Text('EKSPOR LEADERBOARD CSV'))),
          FilledButton(onPressed: _leaveRoom, child: const Text('KEMBALI')),
        ] else if (question != null) ...[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFF173F36), borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              Expanded(child: Text('SOAL ${(current['current_question_index'] as num).toInt() + 1} / ${questions.length}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900))),
              Text('${remaining}s', style: TextStyle(color: remaining <= 5 ? Colors.orangeAccent : Colors.white, fontSize: 23, fontWeight: FontWeight.w900)),
            ]),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE1ECE6))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(question['question_text'].toString(), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, height: 1.25)),
              const SizedBox(height: 16),
              if (isReveal)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFFE5F6EC), borderRadius: BorderRadius.circular(14)),
                  child: Text('Jawaban benar: ${String.fromCharCode(65 + ((current['revealed_correct_index'] as num?)?.toInt() ?? 0))}', style: const TextStyle(color: Color(0xFF176F5D), fontWeight: FontWeight.w900)),
                )
              else if (_host)
                const Text('Pemain sedang menjawab. Tekan tampilkan jawaban saat waktu habis atau semua siap.', style: TextStyle(color: Color(0xFF6F8178)))
              else ...[
                for (var i = 0; i < options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: SizedBox(width: double.infinity, child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: answered ? const Color(0xFF81958C) : const Color(0xFF167D68), padding: const EdgeInsets.symmetric(vertical: 15)),
                      onPressed: answered || remaining == 0 ? null : () => _submitAnswer(i),
                      child: Text('${String.fromCharCode(65 + i)}  •  ${options[i]}', textAlign: TextAlign.center),
                    )),
                  ),
                if (feedback != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(feedback!, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF167D68)))),
              ],
            ]),
          ),
          if (_host) ...[
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: isReveal ? _nextQuestion : _revealAnswer,
              icon: Icon(isReveal ? Icons.skip_next_rounded : Icons.visibility_rounded),
              label: Text(isReveal ? (current['current_question_index'] == questions.length - 1 ? 'LIHAT HASIL AKHIR' : 'SOAL BERIKUTNYA') : 'TAMPILKAN JAWABAN'),
            )),
          ],
          const SizedBox(height: 18),
          _playerList(),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4F8F5),
    appBar: session == null ? AppBar(title: const Text('Live Quiz Marawis')) : null,
    body: SafeArea(child: session == null ? _home() : _room()),
  );
}
