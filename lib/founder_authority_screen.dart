import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'developer_control_screen.dart';
import 'admin_event_controls_screen.dart';
import 'founder_module_screen.dart';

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

  void _openModule(BuildContext context, String key, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FounderModuleScreen(user: user, moduleKey: key, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modules = <_FounderModule>[
      _FounderModule(Icons.security_rounded, 'security', 'Security Command', 'Audit keamanan dan aktivitas akses.'),
      _FounderModule(Icons.history_rounded, 'time_machine', 'Time Machine', 'Riwayat perubahan sistem.'),
      _FounderModule(Icons.science_rounded, 'feature_lab', 'Feature Laboratory', 'Sandbox eksperimen fitur.'),
      _FounderModule(Icons.insights_rounded, 'observatory', 'System Observatory', 'Statistik dan kesehatan database.'),
      _FounderModule(Icons.campaign_rounded, 'broadcast', 'Founder Broadcast', 'Kirim pengumuman prioritas.'),
      _FounderModule(Icons.inventory_2_rounded, 'inventory', 'Developer Inventory', 'Koleksi item eksklusif Founder.'),
      _FounderModule(Icons.auto_awesome_rounded, 'secret_room', 'Secret Room', 'Ruang privat eksperimen Founder.'),
      _FounderModule(Icons.public_rounded, 'founder_world', 'Founder World', 'Ruang identitas dan perjalanan Founder.'),
      _FounderModule(Icons.history_edu_rounded, 'time_capsule', 'Founder Time Capsule', 'Arsip pesan lintas generasi.'),
      _FounderModule(Icons.system_update_alt_rounded, 'version_rollback', 'Version & Rollback', 'Pemantauan rilis aplikasi.'),
      _FounderModule(Icons.backup_rounded, 'system_recovery', 'System Recovery', 'Pemeriksaan koneksi dan recovery.'),
      _FounderModule(Icons.terminal_rounded, 'developer_console', 'Developer Console', 'Diagnostik teknis read-only.'),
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
                onTap: () => _openModule(context, module.key, module.title),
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
                Expanded(child: Text('Modul Founder kini terhubung ke fungsi yang tersedia. Operasi berisiko seperti restore database dan rollback otomatis tetap dikunci sampai backup dan workflow pemulihan tervalidasi.', style: TextStyle(color: Colors.white70, height: 1.4, fontSize: 12))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FounderModule {
  const _FounderModule(this.icon, this.key, this.title, this.subtitle);
  final IconData icon;
  final String key;
  final String title;
  final String subtitle;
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
