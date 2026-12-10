import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MemberDisciplineScreen extends StatefulWidget {
  const MemberDisciplineScreen({super.key, required this.role});
  final String role;

  @override
  State<MemberDisciplineScreen> createState() => _MemberDisciplineScreenState();
}

class _MemberDisciplineScreenState extends State<MemberDisciplineScreen> {
  final db = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> future;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    future = load();
  }

  Future<List<Map<String, dynamic>>> load() async {
    final raw = await db
        .from('members')
        .select('id,display_name,class_name')
        .eq('membership_status', 'aktif')
        .order('display_name');
    final people = List<Map<String, dynamic>>.from(raw);
    for (final p in people) {
      final id = p['id'].toString();
      final a = await db
          .from('attendance')
          .select('id')
          .eq('member_id', id)
          .eq('status', 'alpa');
      final l = await db
          .from('member_warning_letters')
          .select('id,letter_number,issued_at,read_at')
          .eq('member_id', id)
          .isFilter('revoked_at', null)
          .order('issued_at', ascending: false);
      p['alpa'] = a.length;
      p['letters'] = List<Map<String, dynamic>>.from(l);
    }
    return people;
  }

  void refresh() => setState(() => future = load());

  void msg(String s) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
    }
  }

  Future<void> issue(Map<String, dynamic> p) async {
    const threshold = 3;
    String basis = 'conduct';
    final c = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, setDialogState) => AlertDialog(
          title: const Text('Terbitkan Surat Peringatan?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SP akan muncul dan wajib dibaca oleh ${p['display_name']} saat login.',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: basis,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Dasar SP'),
                items: const [
                  DropdownMenuItem(
                    value: 'conduct',
                    child: Text('Pelanggaran perilaku / tata tertib'),
                  ),
                  DropdownMenuItem(
                    value: 'attendance',
                    child: Text('Pelanggaran absensi (3 kali Alpa)'),
                  ),
                ],
                onChanged: (v) => setDialogState(() => basis = v ?? 'conduct'),
              ),
              if (basis == 'attendance' && (p['alpa'] as int) < threshold)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Belum memenuhi 3 kali Alpa. Pilih dasar perilaku jika SP diterbitkan karena pelanggaran lain.',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Isi / alasan surat',
                  hintText: 'Jelaskan pelanggaran secara jelas dan objektif.',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: basis == 'attendance' && (p['alpa'] as int) < threshold
                  ? null
                  : () => Navigator.pop(d, true),
              child: const Text('Terbitkan SP'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) {
      c.dispose();
      return;
    }
    if (c.text.trim().isEmpty) {
      c.dispose();
      msg('Isi alasan SP terlebih dahulu.');
      return;
    }

    setState(() => busy = true);
    try {
      final now = DateTime.now();
      final number =
          'SP-A-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.microsecondsSinceEpoch}';
      await db.from('member_warning_letters').insert({
        'member_id': p['id'],
        'letter_number': number,
        'body': c.text.trim(),
        'absence_count': p['alpa'],
        'basis': basis,
        'issued_by': db.auth.currentUser!.id,
      });
      refresh();
      msg('SP berhasil diterbitkan untuk ${p['display_name']}.');
    } catch (e) {
      msg('Gagal menerbitkan SP: $e');
    } finally {
      if (mounted) setState(() => busy = false);
      c.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!['pengurus', 'pembina'].contains(widget.role)) {
      return const Scaffold(
        body: Center(child: Text('Akses khusus Pengurus/Pembina.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kedisiplinan Anggota & SP'),
        actions: [
          IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (ctx, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) {
            return Center(child: Text('Gagal memuat data: ${s.error}'));
          }
          final people = s.data ?? [];
          return RefreshIndicator(
            onRefresh: () async => refresh(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF174E40), Color(0xFF218B70)],
                    ),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MEMBER DISCIPLINE',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Kedisiplinan Anggota',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'SP dapat diterbitkan setelah 3 kali Alpa atau langsung karena pelanggaran perilaku/tata tertib. Izin dan sakit tidak dihitung.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final p in people)
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(
                                child: Icon(Icons.person_outline),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p['display_name']?.toString() ?? 'Anggota',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      p['class_name']?.toString() ?? '',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${p['alpa']}/3 Alpa',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: (p['alpa'] as int) >= 3
                                      ? Colors.red
                                      : const Color(0xFF167D68),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: ((p['alpa'] as int) / 3)
                                .clamp(0, 1)
                                .toDouble(),
                          ),
                          if ((p['letters'] as List).isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'SP terakhir: ${p['letters'][0]['letter_number']}',
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: busy ? null : () => issue(p),
                                icon: const Icon(Icons.mark_email_unread),
                                label: const Text('Terbitkan SP'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
