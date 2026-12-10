import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DeveloperControlScreen extends StatefulWidget {
  const DeveloperControlScreen({super.key, required this.user});

  final User user;

  @override
  State<DeveloperControlScreen> createState() => _DeveloperControlScreenState();
}

class _DeveloperControlScreenState extends State<DeveloperControlScreen> {
  final _reasonController = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  Map<String, Map<String, dynamic>> _activeBans = {};
  Map<String, dynamic>? _selectedUser;
  bool _loading = true;
  bool _working = false;
  String? _error;
  String? _actionStatus;
  bool _confirmingAction = false;
  String _selectedBanReason = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      final userRows = await client
          .from('profiles')
          .select('id, full_name, email, role')
          .order('full_name');
      final banRows = await client
          .from('account_bans')
          .select('user_id, reason, banned_at, is_active')
          .eq('is_active', true);

      final users = List<Map<String, dynamic>>.from(userRows)
          .where((row) => row['id'].toString() != widget.user.id)
          .toList();
      final bans = <String, Map<String, dynamic>>{};
      for (final row in banRows) {
        final item = Map<String, dynamic>.from(row);
        bans[item['user_id'].toString()] = item;
      }
      if (!mounted) return;
      setState(() {
        _users = users;
        _activeBans = bans;
        if (_selectedUser != null) {
          final matches = users.where((u) => u['id'] == _selectedUser!['id']);
          _selectedUser = matches.isEmpty ? null : matches.first;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredUsers {
    return _users;
  }

  Future<void> _selectUser(Map<String, dynamic> user) async {
    setState(() {
      _selectedUser = user;
      _reasonController.clear();
      _selectedBanReason = '';
      _actionStatus = 'Akun dipilih. Pilih alasan, lalu tekan tombol blokir.';
      _confirmingAction = false;
    });
  }

  Future<void> _confirmAction(String action) async {
    final selected = _selectedUser;
    if (selected == null) {
      setState(() => _actionStatus = 'Pilih akun dari daftar terlebih dahulu.');
      return;
    }
    if (_working) return;

    final isBan = action == 'ban';
    final reason = _selectedBanReason.trim();
    if (isBan && reason.length < 5) {
      setState(() => _actionStatus = 'GAGAL: pilih alasan pemblokiran terlebih dahulu.');
      return;
    }

    // Two-step inline confirmation avoids a dialog that may fail to appear
    // above nested navigators on some mobile layouts.
    if (!_confirmingAction) {
      setState(() {
        _confirmingAction = true;
        _actionStatus = isBan
            ? 'KONFIRMASI: tekan "Ya, blokir akun" sekali lagi untuk melanjutkan.'
            : 'KONFIRMASI: tekan "Ya, pulihkan akun" sekali lagi untuk melanjutkan.';
      });
      return;
    }

    setState(() {
      _working = true;
      _actionStatus = 'Menghubungi server...';
    });

    try {
      final client = Supabase.instance.client;
      final session = client.auth.currentSession;
      if (session == null) {
        throw Exception('Sesi login tidak ditemukan. Keluar lalu login kembali.');
      }

      final payload = <String, dynamic>{
        'action': action,
        'targetUserId': selected['id'].toString(),
      };
      if (isBan) payload['reason'] = reason;

      final response = await client.functions.invoke(
        'developer-account-ban',
        body: payload,
        headers: <String, String>{
          'Authorization': 'Bearer ${session.accessToken}',
        },
      );

      if (response.status < 200 || response.status >= 300) {
        final data = response.data;
        final message = data is Map ? data['error']?.toString() : null;
        throw Exception(message ?? 'Server menolak permintaan (HTTP ${response.status}).');
      }

      if (!mounted) return;
      setState(() {
        _confirmingAction = false;
        _actionStatus = isBan
            ? 'BERHASIL: server menerima pemblokiran akun.'
            : 'BERHASIL: server menerima pemulihan akun.';
      });
      _reasonController.clear();
      _selectedBanReason = '';
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _confirmingAction = false;
        _actionStatus = 'GAGAL: ${error.toString().replaceFirst('Exception: ', '')}';
      });
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Widget _userTile(Map<String, dynamic> user) {
    final id = user['id'].toString();
    final isBanned = _activeBans.containsKey(id);
    final selected = _selectedUser?['id'] == user['id'];
    final name = (user['full_name'] ?? 'Tanpa nama').toString();
    final email = (user['email'] ?? '').toString();
    final role = (user['role'] ?? 'anggota').toString();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      color: selected ? const Color(0xFFEAF4EF) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(
          color: selected ? const Color(0xFF167D68) : const Color(0xFFE5ECE7),
        ),
      ),
      child: ListTile(
        onTap: () => _selectUser(user),
        leading: CircleAvatar(
          backgroundColor: isBanned ? const Color(0xFFFFE8E6) : const Color(0xFFE7F4EE),
          child: Icon(
            isBanned ? Icons.block_rounded : Icons.person_outline_rounded,
            color: isBanned ? const Color(0xFFC4473A) : const Color(0xFF167D68),
          ),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(email + ' · ' + role, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: isBanned
            ? const Chip(
                label: Text('Diblokir'),
                visualDensity: VisualDensity.compact,
                backgroundColor: Color(0xFFFFE8E6),
                labelStyle: TextStyle(color: Color(0xFFB33A32), fontWeight: FontWeight.w800, fontSize: 11),
              )
            : const Icon(Icons.chevron_right_rounded, color: Color(0xFF8A9990)),
      ),
    );
  }

  Widget _reasonOption(String value, String label) {
    final selected = _selectedBanReason == value;
    return Material(
      color: selected ? const Color(0xFFEAF4EF) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _working ? null : () {
          setState(() {
            _selectedBanReason = value;
            _confirmingAction = false;
            _actionStatus = 'Alasan dipilih. Tekan Blokir akun untuk melanjutkan.';
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? const Color(0xFF167D68) : const Color(0xFFE1E9E4),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                color: selected ? const Color(0xFF167D68) : const Color(0xFF8A9990),
                size: 19,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF263B31)))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectedPanel() {
    final selected = _selectedUser!;
    final id = selected['id'].toString();
    final activeBan = _activeBans[id];
    final isBanned = activeBan != null;
    final name = (selected['full_name'] ?? selected['email'] ?? 'Akun').toString();

    return Container(
      padding: const EdgeInsets.all(17),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCE8E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.manage_accounts_rounded, color: Color(0xFF167D68)),
              const SizedBox(width: 9),
              const Expanded(
                child: Text('Pengaturan akun', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
              IconButton(
                onPressed: _working ? null : () => setState(() => _selectedUser = null),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          Text((selected['email'] ?? '').toString(), style: const TextStyle(color: Color(0xFF7B8981), fontSize: 12)),
          const SizedBox(height: 14),
          if (_actionStatus != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _actionStatus!.startsWith('GAGAL') ? const Color(0xFFFFF0EE) : const Color(0xFFEAF4EF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _actionStatus!.startsWith('GAGAL') ? const Color(0xFFE7B7B1) : const Color(0xFFB9D9C8)),
              ),
              child: Text(_actionStatus!, style: TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w700, color: _actionStatus!.startsWith('GAGAL') ? const Color(0xFFB33A32) : const Color(0xFF17634F))),
            ),
          ],
          if (isBanned) ...[
            const Text('Status: akun sedang diblokir', style: TextStyle(color: Color(0xFFB33A32), fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text('Alasan: ' + (activeBan['reason'] ?? '-').toString(), style: const TextStyle(height: 1.45)),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _working ? null : () => _confirmAction('unban'),
                icon: const Icon(Icons.lock_open_rounded),
                label: Text(_working ? 'Menghubungi server...' : (_confirmingAction ? 'Ya, pulihkan akun' : 'Pulihkan akun')),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF167D68)),
              ),
            ),
          ] else ...[
            const Text('Blokir akun', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            const Text(
              'Gunakan hanya untuk pelanggaran berat. Pengguna akan melihat pemberitahuan saat membuka aplikasi.',
              style: TextStyle(color: Color(0xFF718078), fontSize: 12, height: 1.45),
            ),
            const SizedBox(height: 12),
            const Text('Pilih alasan pemblokiran', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            _reasonOption('Pelanggaran berat terhadap aturan komunitas.', 'Pelanggaran aturan komunitas'),
            const SizedBox(height: 7),
            _reasonOption('Melakukan perundungan atau pelecehan terhadap pengguna lain.', 'Perundungan atau pelecehan'),
            const SizedBox(height: 7),
            _reasonOption('Mengirim spam atau mengganggu pengguna secara berulang.', 'Spam atau gangguan berulang'),
            const SizedBox(height: 7),
            _reasonOption('Menyalahgunakan akun atau fitur aplikasi.', 'Penyalahgunaan akun atau fitur'),
            const SizedBox(height: 7),
            _reasonOption('Membagikan konten yang tidak pantas.', 'Konten tidak pantas'),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _working ? null : () => _confirmAction('ban'),
                icon: const Icon(Icons.block_rounded),
                label: Text(_working ? 'Menghubungi server...' : (_confirmingAction ? 'Ya, blokir akun' : 'Blokir akun')),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB33A32)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredUsers;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const SizedBox.shrink(),
        title: const Text('Developer Control'),
        actions: [
          IconButton(
            tooltip: 'Banding akun',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AccountAppealsScreen(user: widget.user))),
            icon: const Icon(Icons.gavel_rounded),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading || _working ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 40),
                          const SizedBox(height: 10),
                          const Text('Data akun belum dapat dimuat.', style: TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
                          const SizedBox(height: 12),
                          FilledButton(onPressed: _load, child: const Text('Coba lagi')),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF173F35), Color(0xFF167D68)],
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.shield_rounded, color: Colors.white, size: 30),
                            SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Developer-only access', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
                                  SizedBox(height: 4),
                                  Text('Kontrol pemblokiran akun Marawis. Akses ini tidak tersedia untuk Pengurus/Pembina lain.', style: TextStyle(color: Color(0xFFD9EEE5), fontSize: 11, height: 1.4)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Padding(
                        padding: EdgeInsets.only(top: 18, bottom: 16),
                        child: Text(
                          'Pilih akun dari daftar untuk membuka pengaturan akun.',
                          style: TextStyle(color: Color(0xFF718078), fontSize: 12),
                        ),
                      ),
                      if (_selectedUser != null) _selectedPanel(),
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Daftar akun', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                          ),
                          Text(_users.length.toString() + ' akun', style: const TextStyle(color: Color(0xFF7B8981), fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (filtered.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(child: Text('Akun tidak ditemukan.')),
                        )
                      else
                        for (final user in filtered) _userTile(user),
                    ],
                  ),
      ),
    );
  }
}


class AccountAppealsScreen extends StatefulWidget {
  const AccountAppealsScreen({super.key, required this.user});
  final User user;
  @override
  State<AccountAppealsScreen> createState() => _AccountAppealsScreenState();
}

class _AccountAppealsScreenState extends State<AccountAppealsScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  bool _working = false;
  String? _error;
  String? _reviewingId;
  String? _decision;
  String? _formError;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final rows = await Supabase.instance.client
          .from('account_appeals')
          .select('id,user_id,message,status,review_note,created_at')
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() => _rows = List<Map<String, dynamic>>.from(rows));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _startReview(Map<String, dynamic> row, String decision) {
    if (_working) return;
    setState(() {
      _reviewingId = row['id'].toString();
      _decision = decision;
      _formError = null;
      _noteController.clear();
    });
  }

  void _cancelReview() {
    if (_working) return;
    setState(() {
      _reviewingId = null;
      _decision = null;
      _formError = null;
      _noteController.clear();
    });
  }

  Future<void> _submitReview(Map<String, dynamic> row) async {
    if (_working) return;
    final note = _noteController.text.trim();
    if (note.length < 5) {
      setState(() => _formError = 'Catatan wajib diisi minimal 5 karakter.');
      return;
    }
    if (note.length > 2000) {
      setState(() => _formError = 'Catatan maksimal 2.000 karakter.');
      return;
    }

    final decision = _decision;
    if (decision != 'approved' && decision != 'rejected') {
      setState(() => _formError = 'Pilih keputusan terlebih dahulu.');
      return;
    }

    setState(() {
      _working = true;
      _formError = null;
    });

    try {
      final client = Supabase.instance.client;
      final session = client.auth.currentSession;
      if (session == null) {
        throw Exception('Sesi Developer tidak ditemukan. Silakan login ulang.');
      }

      final response = await client.functions.invoke(
        'developer-account-ban',
        body: <String, dynamic>{
          'action': 'appeal_review',
          'appealId': row['id'].toString(),
          'decision': decision,
          'reviewNote': note,
        },
        headers: <String, String>{
          'Authorization': 'Bearer ${session.accessToken}',
        },
      );

      if (response.status < 200 || response.status >= 300) {
        final data = response.data;
        final message = data is Map ? data['error']?.toString() : null;
        throw Exception(message ?? 'Server menolak keputusan (HTTP ${response.status}).');
      }
      if (response.data is Map && response.data['success'] != true) {
        throw Exception('Server belum mengonfirmasi penyimpanan keputusan.');
      }

      if (!mounted) return;
      setState(() {
        _reviewingId = null;
        _decision = null;
        _noteController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(decision == 'approved'
              ? 'Banding disetujui. Permintaan pemulihan akun dikirim.'
              : 'Banding ditolak. Akun tetap diblokir.'),
        ),
      );
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() {
          _formError = 'Keputusan gagal: ${e.toString().replaceFirst('Exception: ', '')}';
        });
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Widget _reviewPanel(Map<String, dynamic> row) {
    final approving = _decision == 'approved';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F8F5),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFD6E6DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            approving ? 'Konfirmasi persetujuan banding' : 'Konfirmasi penolakan banding',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            approving
                ? 'Jika dikirim, status banding menjadi disetujui dan sistem akan mencoba memulihkan akun.'
                : 'Jika dikirim, status banding menjadi ditolak dan akun tetap diblokir.',
            style: const TextStyle(fontSize: 12, height: 1.4, color: Color(0xFF65756C)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 132,
            child: TextFormField(
              controller: _noteController,
              enabled: !_working,
              readOnly: false,
              expands: true,
              minLines: null,
              maxLines: null,
              maxLength: 2000,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(
                color: Color(0xFF193B30),
                fontSize: 15,
                height: 1.4,
              ),
              cursorColor: Color(0xFF167D68),
              decoration: InputDecoration(
                labelText: 'Catatan keputusan',
                hintText: 'Tulis alasan keputusan (minimal 5 karakter)',
                errorText: _formError,
                alignLabelWithHint: true,
                contentPadding: const EdgeInsets.all(12),
                filled: true,
                fillColor: const Color(0xFFFFFFFF),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF9AA8A0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF9AA8A0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF167D68), width: 2),
                ),
              ),
            ),
          ),
          if (_formError != null && !_formError!.startsWith('Catatan') && !_formError!.startsWith('Keputusan gagal'))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_formError!, style: const TextStyle(color: Color(0xFFB33A32), fontSize: 12)),
            ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _working ? null : _cancelReview,
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _working ? null : () => _submitReview(row),
                  child: _working
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Kirim keputusan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _appealCard(Map<String, dynamic> row) {
    final id = row['id'].toString();
    final pending = row['status'] == 'pending';
    final reviewing = _reviewingId == id;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE1EAE4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('User ID: ${row['user_id']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 8),
            Text(row['message']?.toString() ?? '-'),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Status: ', style: TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  row['status']?.toString() ?? 'unknown',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: pending ? const Color(0xFFB7791F) : const Color(0xFF167D68),
                  ),
                ),
              ],
            ),
            if (row['review_note'] != null) ...[
              const SizedBox(height: 6),
              Text('Catatan: ${row['review_note']}'),
            ],
            if (pending && !reviewing) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _working ? null : () => _startReview(row, 'rejected'),
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _working ? null : () => _startReview(row, 'approved'),
                      child: const Text('Setujui & pulihkan'),
                    ),
                  ),
                ],
              ),
            ],
            if (reviewing) _reviewPanel(row),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Appeal Center'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading || _working ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: _load, child: const Text('Coba lagi')),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Hanya Developer yang dapat menyetujui atau menolak pengajuan. Tekan salah satu tombol untuk membuka formulir keputusan langsung di kartu banding.',
                      style: TextStyle(color: Color(0xFF65756C), height: 1.5),
                    ),
                    const SizedBox(height: 14),
                    if (_rows.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(30),
                          child: Text('Belum ada pengajuan banding.'),
                        ),
                      ),
                    for (final row in _rows) _appealCard(row),
                  ],
                ),
    );
  }
}
