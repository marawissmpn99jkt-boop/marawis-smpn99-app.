import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'developer_control_screen.dart';
import 'admin_event_controls_screen.dart';

class FounderAuthorityScreen extends StatelessWidget {
  const FounderAuthorityScreen({super.key, required this.user});

  final User user;

  static const _gold = Color(0xFFD6AD55);
  static const _ink = Color(0xFF111827);

  void _openDeveloperControl(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DeveloperControlScreen(user: user)),
    );
  }

  void _openAdminAbuse(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminEventControlsScreen(role: 'developer', userId: user.id),
      ),
    );
  }

  void _showModule(BuildContext context, String title, String description) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modules = <_FounderModule>[
      _FounderModule(Icons.security_rounded, 'Security Command', 'Pemantauan keamanan dan kontrol akses.', 'Pusat keamanan lanjutan perlu dihubungkan ke audit backend sebelum kontrolnya diaktifkan.'),
      _FounderModule(Icons.history_rounded, 'Time Machine', 'Riwayat perubahan dan pemulihan konfigurasi.', 'Riwayat perubahan akan ditampilkan setelah pencatatan versi dan snapshot database tersedia.'),
      _FounderModule(Icons.science_rounded, 'Feature Laboratory', 'Uji fitur sebelum dirilis ke anggota.', 'Laboratorium fitur disiapkan sebagai modul eksperimen terpisah agar percobaan tidak mengubah data produksi.'),
      _FounderModule(Icons.insights_rounded, 'System Observatory', 'Pantau aktivitas dan kesehatan layanan.', 'Panel metrik membutuhkan sumber telemetry dan pemeriksaan database.'),
      _FounderModule(Icons.campaign_rounded, 'Founder Broadcast', 'Pengumuman prioritas dari Founder.', 'Broadcast khusus akan memakai tabel dan kebijakan server tersendiri.'),
      _FounderModule(Icons.inventory_2_rounded, 'Developer Inventory', 'Koleksi badge, tema, dan item eksklusif.', 'Inventaris Founder akan menyimpan item pada profil khusus, bukan sekadar dekorasi lokal.'),
      _FounderModule(Icons.auto_awesome_rounded, 'Secret Room', 'Akses modul eksperimental Founder.', 'Ruang rahasia disiapkan untuk fitur uji coba yang hanya dapat dibuka oleh akun Founder.'),
      _FounderModule(Icons.public_rounded, 'Founder World', 'Ruang virtual identitas Founder.', 'Area virtual akan dibangun sebagai pengalaman interaktif tersendiri.'),
      _FounderModule(Icons.history_edu_rounded, 'Founder Time Capsule', 'Arsip pesan dan perjalanan setiap generasi.', 'Arsip akan menyimpan catatan yang dapat dibaca lintas periode kepengurusan.'),
      _FounderModule(Icons.system_update_alt_rounded, 'Version & Rollback', 'Pantau rilis dan pemulihan versi aplikasi.', 'Rollback harus terhubung ke proses rilis GitHub dan backup yang tervalidasi.'),
      _FounderModule(Icons.backup_rounded, 'System Recovery', 'Status backup dan pemulihan data.', 'Pemulihan data hanya akan diaktifkan setelah backup terjadwal dan prosedur restore diuji.'),
      _FounderModule(Icons.terminal_rounded, 'Developer Console', 'Log teknis, API, dan error aplikasi.', 'Konsol membutuhkan log terpusat; rahasia server tidak akan ditampilkan di aplikasi.'),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1220),
        foregroundColor: Colors.white,
        title: const Text('Founder Authority'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                colors: [Color(0xFF28251F), Color(0xFF514126), Color(0xFF171B28)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: _gold.withValues(alpha: .55)),
              boxShadow: [BoxShadow(color: _gold.withValues(alpha: .12), blurRadius: 28, offset: const Offset(0, 12))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.workspace_premium_rounded, color: _gold, size: 30),
                    SizedBox(width: 9),
                    Text('OFFICIAL FOUNDER', style: TextStyle(color: _gold, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 17),
                const Text('Beyond Administration.', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, height: 1.08)),
                const SizedBox(height: 8),
                Text(
                  'Identitas Founder Pusat Marawis terverifikasi untuk akun ini.',
                  style: TextStyle(color: Colors.white.withValues(alpha: .78), height: 1.45),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .22), borderRadius: BorderRadius.circular(13)),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: _gold, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(user.email ?? user.id, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text('SYSTEM AUTHORITY', style: TextStyle(color: _gold, fontSize: 11, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          _FounderAction(
            icon: Icons.bolt_rounded,
            title: 'Admin Abuse Event',
            subtitle: 'Giant · Gravity · Rainbow · Meteor Shower',
            onTap: () => _openAdminAbuse(context),
            highlighted: true,
          ),
          const SizedBox(height: 10),
          _FounderAction(
            icon: Icons.admin_panel_settings_rounded,
            title: 'Account Authority',
            subtitle: 'Blokir, pulihkan akun, dan tinjau banding',
            onTap: () => _openDeveloperControl(context),
            highlighted: true,
          ),
          const SizedBox(height: 22),
          const Text('FOUNDER EXCLUSIVES', style: TextStyle(color: _gold, fontSize: 11, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: modules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.22,
            ),
            itemBuilder: (context, index) {
              final module = modules[index];
              return _FounderAction(
                icon: module.icon,
                title: module.title,
                subtitle: module.subtitle,
                onTap: () => _showModule(context, module.title, module.description),
              );
            },
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFF172235), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, color: _gold),
                SizedBox(width: 10),
                Expanded(child: Text('Kontrol yang belum terhubung ke backend ditampilkan sebagai modul persiapan dan tidak berpura-pura aktif. Tindakan sensitif wajib diverifikasi server dan dicatat.', style: TextStyle(color: Colors.white70, height: 1.4, fontSize: 12))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FounderModule {
  const _FounderModule(this.icon, this.title, this.subtitle, this.description);
  final IconData icon;
  final String title;
  final String subtitle;
  final String description;
}

class _FounderAction extends StatelessWidget {
  const _FounderAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final borderColor = highlighted ? const Color(0xFFD6AD55) : Colors.white12;
    return Material(
      color: const Color(0xFF172235),
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), border: Border.all(color: borderColor)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: const Color(0xFFD6AD55), size: 23),
              const Spacer(),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
              const SizedBox(height: 4),
              Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 10, height: 1.3)),
            ],
          ),
        ),
      ),
    );
  }
}
