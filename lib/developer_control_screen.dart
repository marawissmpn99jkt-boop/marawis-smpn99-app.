import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DeveloperControlScreen extends StatefulWidget {
  const DeveloperControlScreen({super.key, required this.user});

  final User user;

  @override
  State<DeveloperControlScreen> createState() => _DeveloperControlScreenState();
}

class _DeveloperControlScreenState extends State<DeveloperControlScreen> {
  final _searchController = TextEditingController();
  final _reasonController = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  Map<String, Map<String, dynamic>> _activeBans = {};
  Map<String, dynamic>? _selectedUser;
  bool _loading = true;
  bool _working = false;
  String? _error;
  String _query = '';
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
    _searchController.dispose();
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
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _users;
    return _users.where((user) {
      final name = (user['full_name'] ?? '').toString().toLowerCase();
      final email = (user['email'] ?? '').toString().toLowerCase();
      return name.contains(q) || email.contains(q);
    }).toList();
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
            PopupMenuButton<String>(
              initialValue: _selectedBanReason.isEmpty ? null : _selectedBanReason,
              onSelected: (value) {
                setState(() {
                  _selectedBanReason = value;
                  _confirmingAction = false;
                  _actionStatus = 'Alasan dipilih. Tekan Blokir akun untuk melanjutkan.';
                });
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'Pelanggaran berat terhadap aturan komunitas.', child: Text('Pelanggaran aturan komunitas')),
                PopupMenuItem(value: 'Melakukan perundungan atau pelecehan terhadap pengguna lain.', child: Text('Perundungan atau pelecehan')),
                PopupMenuItem(value: 'Mengirim spam atau mengganggu pengguna secara berulang.', child: Text('Spam atau gangguan berulang')),
                PopupMenuItem(value: 'Menyalahgunakan akun atau fitur aplikasi.', child: Text('Penyalahgunaan akun atau fitur')),
                PopupMenuItem(value: 'Membagikan konten yang tidak pantas.', child: Text('Konten tidak pantas')),
              ],
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 62),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FBF9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF167D68), width: 1.3),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedBanReason.isEmpty ? 'Ketuk untuk memilih alasan...' : _selectedBanReason,
                        style: TextStyle(
                          color: _selectedBanReason.isEmpty ? const Color(0xFF718078) : const Color(0xFF20352C),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_drop_down_circle_outlined, color: Color(0xFF167D68)),
                  ],
                ),
              ),
            ),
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
        title: const Text('Developer Control'),
        actions: [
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
                      SizedBox(
                        height: 58,
                        child: TextField(
                          controller: _searchController,
                          maxLines: 1,
                          minLines: 1,
                          expands: false,
                          textAlignVertical: TextAlignVertical.center,
                          onChanged: (value) => setState(() => _query = value),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFFF8FBF9),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                            hintText: 'Cari nama atau email akun...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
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
