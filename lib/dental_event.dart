import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
        width: double.infinity, padding: const EdgeInsets.all(22),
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
            Text('Halo, ${widget.displayName}! Klinik virtual Abbas Dental sudah buka. Bangun klinik, rancang aksesori senyum, dan layani pelanggan di dunia game.', style: const TextStyle(color: Color(0xFFE0FFFF), fontSize: 12, height: 1.55)),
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

class DentalEventOverview extends StatefulWidget {
  const DentalEventOverview({super.key});
  @override State<DentalEventOverview> createState() => _DentalEventOverviewState();
}

class _DentalEventOverviewState extends State<DentalEventOverview> {
  static const _teal = Color(0xFF137D8D);
  static const _ink = Color(0xFF174D5A);
  int _tab = 0, _coins = 500, _level = 1, _xp = 0, _energy = 100, _hunger = 15;
  int _materials = 3, _stock = 0, _decor = 0, _clinicLevel = 1, _served = 0;
  bool _loading = true;
  final List<String> _orders = ['Mika • Paket Basic', 'Rafa • Aksesori Bintang', 'Naya • Paket Premium'];
  final List<String> _names = ['Alya', 'Rafi', 'Nadine', 'Dimas', 'Zahra', 'Keenan', 'Safa', 'Arka'];

  @override void initState() { super.initState(); _loadGame(); }

  Future<void> _loadGame() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _coins = p.getInt('abbas_coins') ?? 500; _level = p.getInt('abbas_level') ?? 1;
      _xp = p.getInt('abbas_xp') ?? 0; _energy = p.getInt('abbas_energy') ?? 100;
      _hunger = p.getInt('abbas_hunger') ?? 15; _materials = p.getInt('abbas_materials') ?? 3;
      _stock = p.getInt('abbas_stock') ?? 0; _decor = p.getInt('abbas_decor') ?? 0;
      _clinicLevel = p.getInt('abbas_clinic') ?? 1; _served = p.getInt('abbas_served') ?? 0;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('abbas_coins', _coins); await p.setInt('abbas_level', _level);
    await p.setInt('abbas_xp', _xp); await p.setInt('abbas_energy', _energy);
    await p.setInt('abbas_hunger', _hunger); await p.setInt('abbas_materials', _materials);
    await p.setInt('abbas_stock', _stock); await p.setInt('abbas_decor', _decor);
    await p.setInt('abbas_clinic', _clinicLevel); await p.setInt('abbas_served', _served);
  }

  void _toast(String message) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message))); }
  void _gainXp(int value) { _xp += value; while (_xp >= _level * 100) { _xp -= _level * 100; _level++; _coins += 100; _toast('LEVEL UP! Klinik kamu sekarang level $_level. +100 🪙'); } }
  void _act(VoidCallback action) { if (_energy < 10) { _toast('Energi habis. Istirahat dulu ya!'); return; } setState(() { action(); _energy = (_energy - 10).clamp(0, 100); _hunger = (_hunger + 8).clamp(0, 100); }); _save(); }

  @override Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final pages = [_home(), _factory(), _studio(), _customers(), _clinic()];
    return Scaffold(
      backgroundColor: const Color(0xFFF0F8FA),
      appBar: AppBar(backgroundColor: const Color(0xFFF0F8FA), title: const Text('ABBAS DENTAL WORLD', style: TextStyle(fontWeight: FontWeight.w900, color: _ink, letterSpacing: .3, fontSize: 16)), actions: [IconButton(tooltip: 'Simpan progres', onPressed: _save, icon: const Icon(Icons.save_outlined, color: _teal))]),
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: NavigationBar(backgroundColor: Colors.white, indicatorColor: const Color(0xFFD8F2F2), selectedIndex: _tab, onDestinationSelected: (v) => setState(() => _tab = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.factory_rounded), label: 'Factory'),
        NavigationDestination(icon: Icon(Icons.auto_awesome_rounded), label: 'Studio'),
        NavigationDestination(icon: Icon(Icons.people_alt_rounded), label: 'Pelanggan'),
        NavigationDestination(icon: Icon(Icons.storefront_rounded), label: 'Klinik'),
      ]),
    );
  }

  Widget _page(List<Widget> children) => ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: children);
  Widget _panel({required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) => Container(padding: padding, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFD9EAEC)), boxShadow: const [BoxShadow(color: Color(0x0C126B83), blurRadius: 15, offset: Offset(0, 5))]), child: child);
  Widget _heading(String title, String subtitle) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: _ink, fontSize: 21, fontWeight: FontWeight.w900)), const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: Color(0xFF72929A), fontSize: 12))]));
  Widget _stat(String icon, String label, String value) => Expanded(child: _panel(padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 9), child: Column(children: [Text(icon, style: const TextStyle(fontSize: 20)), const SizedBox(height: 5), Text(value, style: const TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 16)), Text(label, style: const TextStyle(color: Color(0xFF789198), fontSize: 10))])));
  Widget _action(String title, String subtitle, IconData icon, VoidCallback onTap, {String? cost}) => _panel(child: Row(children: [Container(width: 43, height: 43, decoration: BoxDecoration(color: const Color(0xFFE4F5F5), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: _teal)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.w900)), const SizedBox(height: 3), Text(subtitle, style: const TextStyle(color: Color(0xFF789198), fontSize: 11))])), if (cost != null) Text(cost, style: const TextStyle(color: _teal, fontWeight: FontWeight.w900)), const SizedBox(width: 5), IconButton(onPressed: onTap, icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: _teal))]));
  
  Widget _home() => _page([
    _panel(child: Container(width: double.infinity, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF10596A), Color(0xFF38AAB0)]), borderRadius: BorderRadius.all(Radius.circular(14))), padding: const EdgeInsets.all(18), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('🦷 ABBAS DENTAL', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)), SizedBox(height: 6), Text('Bangun klinik impianmu. Layani pelanggan. Jadi dental entrepreneur!', style: TextStyle(color: Color(0xFFD9FFFF), fontSize: 12, height: 1.4))]))),
    const SizedBox(height: 14),
    Row(children: [_stat('🪙', 'Koin', '$_coins'), const SizedBox(width: 8), _stat('⭐', 'Level', '$_level'), const SizedBox(width: 8), _stat('😊', 'Pelanggan', '$_served')]),
    const SizedBox(height: 14),
    _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('KONDISI KARAKTER', style: TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 12)),
      const SizedBox(height: 12), _meter('⚡ Energi', _energy, const Color(0xFF26A6A0)), const SizedBox(height: 9), _meter('🍔 Lapar', _hunger, const Color(0xFFE6A24A)),
      const SizedBox(height: 12), Row(children: [Expanded(child: OutlinedButton.icon(onPressed: () => setState(() { _energy = 100; _save(); }), icon: const Icon(Icons.bedtime_outlined), label: const Text('Istirahat'))), const SizedBox(width: 8), Expanded(child: FilledButton.icon(onPressed: () { if (_coins < 25) { _toast('Koin belum cukup.'); return; } setState(() { _coins -= 25; _hunger = 0; }); _save(); }, icon: const Icon(Icons.restaurant), label: const Text('Makan 25'))) ])
    ])),
    const SizedBox(height: 14),
    _heading('MISI HARI INI', 'Selesaikan aktivitas untuk mengembangkan bisnismu.'),
    _action('Produksi 1 paket', 'Buat stok paket dental di Factory', Icons.precision_manufacturing, () => setState(() => _tab = 1)),
    const SizedBox(height: 9), _action('Buat aksesori', 'Rancang aksesori dekoratif', Icons.auto_awesome, () => setState(() => _tab = 2)),
    const SizedBox(height: 9), _action('Layani pelanggan', 'Ambil pesanan dan dapatkan koin', Icons.people_alt, () => setState(() => _tab = 3)),
    const SizedBox(height: 9), _action('Kembangkan klinik', 'Upgrade ruangan dan kapasitas', Icons.storefront, () => setState(() => _tab = 4)),
    const SizedBox(height: 16), _panel(child: Row(children: [const Icon(Icons.stars_rounded, color: Color(0xFFE6A32B), size: 30), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('PROGRES LEVEL $_level', style: const TextStyle(color: _ink, fontWeight: FontWeight.w900)), const SizedBox(height: 7), LinearProgressIndicator(value: _xp / (_level * 100), minHeight: 7, borderRadius: BorderRadius.circular(8), color: _teal, backgroundColor: const Color(0xFFE4F0F1)), const SizedBox(height: 4), Text('$_xp / ${_level * 100} XP', style: const TextStyle(color: Color(0xFF789198), fontSize: 10))]))]))
  ]);

  Widget _meter(String label, int value, Color color) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Text(label, style: const TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w700)), const Spacer(), Text('$value%', style: const TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w900))]), const SizedBox(height: 5), ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: value / 100, minHeight: 8, color: color, backgroundColor: const Color(0xFFEAF1F2)))]);

  Widget _factory() => _page([
    _heading('DENTAL FACTORY', 'Produksi item game untuk memenuhi pesanan klinik.'),
    _panel(child: Column(children: [const Text('🏭', style: TextStyle(fontSize: 54)), const Text('WORKSHOP ABBAS', style: TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 18)), const SizedBox(height: 6), Text('Bahan tersedia: $_materials • Stok paket: $_stock', style: const TextStyle(color: Color(0xFF789198), fontSize: 12)), const SizedBox(height: 14), FilledButton.icon(onPressed: () => _act(() { if (_materials < 1) { _toast('Bahan habis! Beli bahan dulu.'); return; } _materials--; _stock++; _gainXp(20); _toast('Satu paket berhasil diproduksi! +20 XP'); }), icon: const Icon(Icons.precision_manufacturing), label: const Text('PRODUKSI PAKET • 10 ENERGI'))])),
    const SizedBox(height: 12), _action('Beli bahan produksi', 'Tambah 3 bahan untuk workshop', Icons.inventory_2, () { if (_coins < 60) { _toast('Koin tidak cukup.'); return; } setState(() { _coins -= 60; _materials += 3; }); _save(); }, cost: '60 🪙'),
    const SizedBox(height: 12), _panel(child: const Text('Catatan: seluruh proses di sini adalah crafting fiktif dalam game, bukan panduan tindakan medis.', style: TextStyle(color: Color(0xFF789198), fontSize: 11, height: 1.5)))
  ]);

  Widget _studio() => _page([
    _heading('JEWELRY BRACES STUDIO', 'Bikin gaya aksesori senyum untuk karakter game.'),
    _panel(child: Column(children: [Container(width: 150, height: 120, decoration: BoxDecoration(color: const Color(0xFFE8F8F7), borderRadius: BorderRadius.circular(22)), child: Center(child: Text(_decor == 0 ? '😁' : '😁✨', style: const TextStyle(fontSize: 65)))), const SizedBox(height: 10), Text('Koleksi aksesori: $_decor', style: const TextStyle(color: _ink, fontWeight: FontWeight.w900)), const SizedBox(height: 5), const Text('Pilih ornamen, warna, dan gaya karakter.', style: TextStyle(color: Color(0xFF789198), fontSize: 11)), const SizedBox(height: 12), Wrap(spacing: 8, children: [for (final emoji in ['💎', '⭐', '🌈', '💠']) ActionChip(avatar: Text(emoji), label: const Text('Pilih'), onPressed: () => _act(() { if (_materials < 1) { _toast('Bahan habis.'); return; } _materials--; _decor++; _gainXp(15); _toast('Aksesori berhasil dibuat!'); }))]) ])),
    const SizedBox(height: 12), _action('Beli bahan aksesori', 'Tambah 3 bahan crafting', Icons.shopping_bag_outlined, () { if (_coins < 60) { _toast('Koin tidak cukup.'); return; } setState(() { _coins -= 60; _materials += 3; }); _save(); }, cost: '60 🪙')
  ]);

  Widget _customers() => _page([
    _heading('CUSTOMER SIMULATOR', 'Karakter pelanggan datang membawa pesanan.'),
    _panel(child: Row(children: [const Text('🛎️', style: TextStyle(fontSize: 42)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('KLINIK SEDANG BUKA', style: TextStyle(color: _ink, fontWeight: FontWeight.w900)), Text('Pelanggan terlayani: $_served', style: const TextStyle(color: Color(0xFF789198), fontSize: 11))]))])),
    const SizedBox(height: 12),
    for (var i = 0; i < _orders.length; i++) ...[
      _panel(child: Row(children: [Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFE4F5F5), borderRadius: BorderRadius.circular(16)), child: Center(child: Text(['🧑🏻', '👩🏽', '🧑🏾'][i % 3], style: const TextStyle(fontSize: 27)))), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_orders[i].split(' • ').first, style: const TextStyle(color: _ink, fontWeight: FontWeight.w900)), const SizedBox(height: 3), Text(_orders[i].split(' • ').last, style: const TextStyle(color: Color(0xFF789198), fontSize: 11))])), FilledButton(onPressed: () => _serve(i), child: const Text('Layani'))])),
      const SizedBox(height: 9)
    ],
    OutlinedButton.icon(onPressed: () { setState(() { _orders.add('${_names[_served % _names.length]} • Paket Basic'); }); _save(); }, icon: const Icon(Icons.person_add_alt_1), label: const Text('Panggil pelanggan baru'))
  ]);

  void _serve(int index) {
    if (_stock < 1) { _toast('Stok paket kosong. Produksi dulu di Factory!'); setState(() => _tab = 1); return; }
    if (_energy < 10) { _toast('Energi kurang. Istirahat dulu!'); return; }
    setState(() { _stock--; _coins += 120 + (_clinicLevel * 10); _served++; _energy = (_energy - 10).clamp(0, 100); _hunger = (_hunger + 8).clamp(0, 100); _orders.removeAt(index); _gainXp(35); });
    _save(); _toast('Pesanan selesai! Kamu mendapat koin dan 35 XP.');
  }

  Widget _clinic() => _page([
    _heading('DENTAL TYCOON', 'Mulai dari kios kecil dan kembangkan klinik virtual.'),
    _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 155,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFD8F3F0), Color(0xFFEFF9FA)]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.apartment_rounded, size: 90, color: Color(0xFF3B9DA5)),
                Positioned(
                  bottom: 12,
                  child: Text(
                    'ABBAS DENTAL • LEVEL $_clinicLevel',
                    style: const TextStyle(color: _ink, fontWeight: FontWeight.w900, letterSpacing: 1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          Text('Kapasitas klinik: ${_clinicLevel * 2} pelanggan • Dekorasi: $_decor', style: const TextStyle(color: Color(0xFF789198), fontSize: 11)),
          const SizedBox(height: 10),
          Text('Upgrade berikutnya: ${_clinicLevel * 250} koin', style: const TextStyle(color: _ink, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                final cost = _clinicLevel * 250;
                if (_coins < cost) { _toast('Koin belum cukup. Layani pelanggan lagi!'); return; }
                setState(() { _coins -= cost; _clinicLevel++; _gainXp(50); });
                _save();
                _toast('Klinik berhasil di-upgrade!');
              },
              icon: const Icon(Icons.upgrade_rounded),
              label: const Text('UPGRADE KLINIK'),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 12), _action('Dekorasi interior', 'Beli dekorasi untuk klinik virtual', Icons.chair_alt_rounded, () { if (_coins < 80) { _toast('Koin belum cukup.'); return; } setState(() { _coins -= 80; _decor++; }); _save(); }, cost: '80 🪙'),
    const SizedBox(height: 12), _panel(child: const Text('Tujuan event: produksi item, desain aksesori, layani pelanggan, kumpulkan koin, dan tingkatkan klinik sampai jadi pusat dental paling ramai!', style: TextStyle(color: Color(0xFF789198), fontSize: 12, height: 1.5)))
  ]);
}
