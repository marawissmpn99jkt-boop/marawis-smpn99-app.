import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Abbas Dental Event runs as a temporary visual theme inside the existing app.
bool isDentalEventActive(DateTime now) =>
    !now.isBefore(DateTime(2026, 11, 30)) && now.isBefore(DateTime(2027, 1, 1));

class DentalDashboardHero extends StatefulWidget {
  const DentalDashboardHero({super.key, required this.displayName, required this.roleLabel, required this.onEnter});
  final String displayName;
  final String roleLabel;
  final VoidCallback onEnter;
  @override State<DentalDashboardHero> createState() => _DentalDashboardHeroState();
}

class _DentalDashboardHeroState extends State<DentalDashboardHero> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();
  @override void dispose() { _motion.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => AnimatedBuilder(
    animation: _motion,
    builder: (context, _) {
      final float = math.sin(_motion.value * math.pi * 2) * 5;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(27),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0E5269), Color(0xFF147E91), Color(0xFF43B8B6)]),
          border: Border.all(color: const Color(0xFF8BD9D9), width: 1.2),
          boxShadow: const [BoxShadow(color: Color(0x26349EAE), blurRadius: 25, offset: Offset(0, 10))],
        ),
        child: Stack(children: [
          Positioned(right: 0, top: -17, child: Transform.translate(offset: Offset(0, float), child: Icon(Icons.health_and_safety_rounded, size: 120, color: Colors.white.withValues(alpha: .09)))),
          Positioned(right: 12, bottom: 12, child: Transform.translate(offset: Offset(0, -float), child: Text('🦷', style: TextStyle(fontSize: 66, color: Colors.white.withValues(alpha: .9))))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7), decoration: BoxDecoration(color: const Color(0x3329C4C8), borderRadius: BorderRadius.circular(30), border: Border.all(color: const Color(0x668DE4E0))), child: const Text('✦  MARAWIS MONTHLY EVENT  •  SPECIAL EDITION', style: TextStyle(color: Color(0xFFC8FFFF), fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w900))),
            const SizedBox(height: 17),
            const Text('ABBAS DENTAL', style: TextStyle(color: Colors.white, fontSize: 31, height: 1, letterSpacing: -.9, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            const Text('A SMILE-BUILDING ADVENTURE', style: TextStyle(color: Color(0xFFB9F8F1), fontSize: 10, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
            const SizedBox(height: 13),
            Text('Halo, ${widget.displayName}! Klinik virtual Abbas Dental sudah buka. Bangun klinik, rancang aksesori senyum, dan jelajahi event spesial Marawis.', style: const TextStyle(color: Color(0xFFE0FFFF), fontSize: 12, height: 1.55)),
            const SizedBox(height: 15),
            Row(children: [const Icon(Icons.calendar_month_rounded, size: 15, color: Color(0xFFB9F8F1)), const SizedBox(width: 7), const Text('ABBAS DENTAL EVENT  •  DECEMBER 2026', style: TextStyle(color: Color(0xFFC8FFFF), fontSize: 9, letterSpacing: .65, fontWeight: FontWeight.w900)), const Spacer(), Text(widget.roleLabel.toUpperCase(), style: const TextStyle(color: Color(0xFFD6F4F1), fontSize: 9, letterSpacing: .8, fontWeight: FontWeight.w800))]),
            const SizedBox(height: 17),
            SizedBox(width: double.infinity, height: 48, child: FilledButton.icon(onPressed: widget.onEnter, style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE5FFFF), foregroundColor: const Color(0xFF10596A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), icon: const Icon(Icons.explore_rounded, size: 18), label: const Text('JELAJAHI ABBAS DENTAL', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .8)))),
          ]),
        ]),
      );
    },
  );
}

class DentalEventOverview extends StatelessWidget {
  const DentalEventOverview({super.key});
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF0F8FA),
    appBar: AppBar(title: const Text('Abbas Dental Event'), backgroundColor: const Color(0xFFF0F8FA)),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(colors: [Color(0xFF10596A), Color(0xFF43B8B6)])), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('🦷 ABBAS DENTAL WORLD', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)), SizedBox(height: 8), Text('Satu dunia virtual, empat aktivitas yang saling terhubung.', style: TextStyle(color: Color(0xFFD9FFFF), height: 1.5))])),
      const SizedBox(height: 16),
      _DentalModeCard(icon: Icons.storefront_rounded, title: 'Dental Tycoon', detail: 'Mulai dari kios kecil, tata ruang, dan kembangkan klinik virtual.'),
      _DentalModeCard(icon: Icons.precision_manufacturing_rounded, title: 'Dental Factory', detail: 'Buat item dental virtual dan kelola inventaris produksi.'),
      _DentalModeCard(icon: Icons.auto_awesome_rounded, title: 'Jewelry Braces Studio', detail: 'Kreasikan aksesori behel dekoratif dengan warna dan ornamen.'),
      _DentalModeCard(icon: Icons.people_alt_rounded, title: 'Customer Simulator', detail: 'Temui karakter pelanggan dan selesaikan pesanan dalam permainan.'),
      const SizedBox(height: 10),
      const Text('Mode permainan terhubung dalam satu progres event. Fitur simulasi dan sistem 3D lengkap akan dibangun pada tahap pengembangan game berikutnya.', style: TextStyle(color: Color(0xFF587780), fontSize: 12, height: 1.55)),
    ]),
  );
}

class _DentalModeCard extends StatelessWidget {
  const _DentalModeCard({required this.icon, required this.title, required this.detail});
  final IconData icon; final String title, detail;
  @override Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD8EBED))), child: Row(children: [Container(width: 43, height: 43, decoration: BoxDecoration(color: const Color(0xFFE5F6F6), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: const Color(0xFF16869A))), const SizedBox(width: 13), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Color(0xFF195A68), fontWeight: FontWeight.w900)), const SizedBox(height: 4), Text(detail, style: const TextStyle(color: Color(0xFF718A90), fontSize: 11, height: 1.4))]))]));
}
