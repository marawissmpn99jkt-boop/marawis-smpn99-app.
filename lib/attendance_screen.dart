import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'attendance_rules.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, required this.role});
  final String role;
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _db = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _future;
  bool _saving = false;
  bool get _admin => widget.role == 'pengurus' || widget.role == 'pembina';

  @override
  void initState() { super.initState(); _future = _load(); }

  Future<List<Map<String, dynamic>>> _load() async {
    if (_admin) {
      final rows = await _db.from('activities').select('id,title,starts_at').order('starts_at', ascending: false);
      return List<Map<String, dynamic>>.from(rows);
    }
    final rows = await _db.from('attendance').select('id,activity_id,status,created_at')
      .eq('member_id', _db.auth.currentUser!.id).order('created_at', ascending: false);
    final records = List<Map<String, dynamic>>.from(rows);
    if (records.isEmpty) return records;
    final ids = records.map((e) => e['activity_id']).toSet().toList();
    final activities = await _db.from('activities').select('id,title,starts_at').inFilter('id', ids);
    final byId = {for (final a in activities) a['id'].toString(): a};
    for (final record in records) { record['activity'] = byId[record['activity_id'].toString()]; }
    return records;
  }

  void _refresh() => setState(() => _future = _load());

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'Waktu tidak tersedia';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} • ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _statusLabel(String value) {
    switch (value) {
      case 'izin': return 'Izin';
      case 'sakit': return 'Sakit';
      case 'alpa': return 'Alpa';
      default: return 'Hadir';
    }
  }

  Future<void> _manageActivity(Map<String, dynamic> activity) async {
    final id = activity['id'] as int;
    final Map<String, String> statuses = {};
    try {
      final members = await _db.from('members').select('id,display_name,class_name')
        .eq('membership_status', 'aktif').order('display_name');
      final existing = await _db.from('attendance').select('member_id,status').eq('activity_id', id);
      for (final row in existing) { statuses[row['member_id'].toString()] = row['status'].toString(); }
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context, isScrollControlled: true, useSafeArea: true,
        builder: (sheetContext) => StatefulBuilder(
          builder: (context, setSheetState) => SizedBox(
            height: MediaQuery.of(context).size.height * 0.82,
            child: Column(children: [
              Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Kelola absensi', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4), Text(activity['title'].toString(), style: const TextStyle(color: Color(0xFF167D68))),
                Text(_date(activity['starts_at'])),
              ])),
              const Divider(height: 1),
              Expanded(child: ListView.separated(
                padding: const EdgeInsets.all(16), itemCount: members.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final member = members[index];
                  final memberId = member['id'].toString();
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text((member['display_name'] ?? 'Anggota').toString(), maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: (member['class_name'] ?? '').toString().isEmpty ? null : Text(member['class_name'].toString()),
                    trailing: SizedBox(
                      width: 132,
                      child: DropdownButton<String>(
                      value: statuses[memberId],
                      hint: const Text('Pilih status'),
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'hadir', child: Text('Hadir')),
                        DropdownMenuItem(value: 'izin', child: Text('Izin')),
                        DropdownMenuItem(value: 'sakit', child: Text('Sakit')),
                        DropdownMenuItem(value: 'alpa', child: Text('Alpa')),
                      ],
                      onChanged: (value) { if (value != null) {
                        setSheetState(() => statuses[memberId] = value);
                      } },
                    ),
                    ),
                  );
                },
              )),
              Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 18), child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : () async {
                    if (members.isEmpty) {
                      _notify('Belum ada anggota aktif yang dapat dicatat.');
                      return;
                    }
                    final memberIds = members.map((member) => member['id'].toString());
                    if (!hasCompleteAttendance(memberIds, statuses)) {
                      _notify('Pilih status untuk semua anggota sebelum menyimpan.');
                      return;
                    }
                    setState(() => _saving = true);
                    try {
                      final rows = members.map((member) => {
                        'activity_id': id,
                        'member_id': member['id'],
                        'status': statuses[member['id'].toString()]!,
                        'marked_by': _db.auth.currentUser!.id,
                      }).toList();
                      if (rows.isNotEmpty) {
                        await _db.from('attendance').upsert(rows, onConflict: 'activity_id,member_id');
                      }
                      if (sheetContext.mounted) {
                        Navigator.pop(sheetContext);
                      }
                      _refresh();
                      _notify('Absensi berhasil disimpan.');
                    } catch (error) {
                      _notify('Gagal menyimpan absensi: $error');
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
                  child: _saving ? const CircularProgressIndicator() : const Text('Simpan absensi'),
                ),
              )),
            ]),
          ),
        ),
      );
    } catch (error) { _notify('Data anggota/absensi gagal dimuat: $error'); }
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Absensi'),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Container(
                margin: const EdgeInsets.all(22),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE5EEE8)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 42, color: Color(0xFF167D68)),
                    const SizedBox(height: 14),
                    const Text('Data absensi belum bisa dimuat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    const Text('Periksa koneksi internet, lalu coba muat ulang.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF718078))),
                    const SizedBox(height: 14),
                    FilledButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded), label: const Text('Coba lagi')),
                  ],
                ),
              ),
            );
          }

          final rows = snapshot.data ?? [];
          final present = _admin ? 0 : rows.where((row) => row['status']?.toString() == 'hadir').length;
          final absent = _admin ? 0 : rows.where((row) => row['status']?.toString() == 'izin' || row['status']?.toString() == 'sakit' || row['status']?.toString() == 'alpa').length;

          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF176F5D), Color(0xFF249477)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: const [
                      BoxShadow(color: Color(0x24167D68), blurRadius: 22, offset: Offset(0, 10)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_admin ? 'PUSAT KEHADIRAN' : 'RIWAYAT KEHADIRAN', style: const TextStyle(color: Color(0xFFD7F1E7), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                            const SizedBox(height: 9),
                            Text(_admin ? 'Kelola absensi kegiatan' : 'Pantau kehadiranmu', style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, height: 1.15)),
                            const SizedBox(height: 7),
                            Text(_admin ? 'Pilih kegiatan untuk mencatat kehadiran anggota.' : 'Semua catatan latihan dan kegiatanmu tersimpan di sini.', style: const TextStyle(color: Color(0xFFE4F5ED), height: 1.45, fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(19)),
                        child: const Icon(Icons.fact_check_rounded, color: Colors.white, size: 30),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: _attendanceMetric('TOTAL CATATAN', rows.length.toString(), Icons.event_note_rounded)),
                    if (!_admin) ...[
                      const SizedBox(width: 10),
                      Expanded(child: _attendanceMetric('HADIR', present.toString(), Icons.check_circle_outline_rounded)),
                      const SizedBox(width: 10),
                      Expanded(child: _attendanceMetric('LAINNYA', absent.toString(), Icons.info_outline_rounded)),
                    ],
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: Text(_admin ? 'Daftar kegiatan' : 'Aktivitas terbaru', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF193B30)))),
                    Text('${rows.length} data', style: const TextStyle(fontSize: 11, color: Color(0xFF829087), fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE5EEE8))),
                    child: Column(
                      children: [
                        Container(width: 62, height: 62, decoration: BoxDecoration(color: const Color(0xFFEAF5EF), borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.event_available_rounded, size: 30, color: Color(0xFF167D68))),
                        const SizedBox(height: 14),
                        Text(_admin ? 'Belum ada kegiatan' : 'Belum ada catatan absensi', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF193B30))),
                        const SizedBox(height: 6),
                        Text(_admin ? 'Buat jadwal kegiatan terlebih dahulu untuk mulai mencatat kehadiran.' : 'Catatan kehadiranmu akan muncul setelah pengurus mengisi absensi.', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF7A8981), height: 1.5, fontSize: 12)),
                      ],
                    ),
                  )
                else
                  ...rows.map((row) {
                    if (_admin) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE5EEE8))),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                          leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: const Color(0xFFEAF5EF), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.calendar_month_rounded, color: Color(0xFF167D68))),
                          title: Text(row['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF193B30))),
                          subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text(_date(row['starts_at']), style: const TextStyle(color: Color(0xFF829087), fontSize: 12))),
                          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: Color(0xFF829087)),
                          onTap: () => _manageActivity(row),
                        ),
                      );
                    }
                    final activity = row['activity'] as Map<String, dynamic>?;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE5EEE8))),
                      child: Row(
                        children: [
                          Container(width: 44, height: 44, decoration: BoxDecoration(color: const Color(0xFFEAF5EF), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.fact_check_rounded, color: Color(0xFF167D68))),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(activity?['title']?.toString() ?? 'Kegiatan', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF193B30))),
                            const SizedBox(height: 5),
                            Text(_date(activity?['starts_at']), style: const TextStyle(color: Color(0xFF829087), fontSize: 11)),
                          ])),
                          const SizedBox(width: 8),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7), decoration: BoxDecoration(color: const Color(0xFFEAF5EF), borderRadius: BorderRadius.circular(30)), child: Text(_statusLabel(row['status'].toString()), style: const TextStyle(color: Color(0xFF167D68), fontWeight: FontWeight.w800, fontSize: 11))),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _attendanceMetric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE5EEE8))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF167D68)),
          const SizedBox(height: 9),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF193B30))),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, letterSpacing: .45, fontWeight: FontWeight.w800, color: Color(0xFF829087))),
        ],
      ),
    );
  }
}
}
