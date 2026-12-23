import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class LiveQuizScreen extends StatelessWidget {
  const LiveQuizScreen({super.key, required this.role});
  final String role;

  static final Uri _examUri = Uri.parse(
    'https://marawissmpn99jkt-boop.github.io/MarawisExam/',
  );

  Future<void> _openExam(BuildContext context) async {
    try {
      final opened = await launchUrl(
        _examUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka Marawis Exam. Coba lagi.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuka Marawis Exam. Periksa koneksi internet.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = role == 'pengurus' || role == 'pembina';
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FC),
      appBar: AppBar(
        title: const Text('Quiz Marawis'),
        backgroundColor: const Color(0xFFF4F8FC),
        foregroundColor: const Color(0xFF17324F),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF155A9C), Color(0xFF3289CC)],
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24155A9C),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_user_rounded, color: Colors.white, size: 34),
                  SizedBox(height: 18),
                  Text(
                    'MARAWIS EXAM',
                    style: TextStyle(
                      color: Color(0xFFDCEEFF),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                  SizedBox(height: 9),
                  Text(
                    'Pusat seluruh ujian Marawis.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Mulai sekarang, pengerjaan ujian dilakukan melalui portal Marawis Exam agar aturan ujian dan pemantauan kamera berlaku pada satu jalur yang sama.',
                    style: TextStyle(color: Color(0xFFEAF5FF), height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE1EAF2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.camera_alt_rounded, color: Color(0xFF1769AA)),
                      SizedBox(width: 9),
                      Text(
                        'Aturan pengerjaan ujian',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '• Gunakan portal Marawis Exam untuk mengerjakan ujian.\n'
                    '• Izinkan akses kamera saat diminta.\n'
                    '• Kamera harus aktif selama ujian sesuai aturan yang berlaku.\n'
                    '• Jika kamera atau izin akses bermasalah, hubungi Pengurus/Pembina.',
                    style: TextStyle(color: Color(0xFF53677A), height: 1.6),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAdmin
                        ? 'Pengurus/Pembina: pengelolaan ujian juga dilakukan melalui portal Marawis Exam.'
                        : 'Anggota: tekan tombol di bawah untuk masuk dan mengerjakan ujian.',
                    style: const TextStyle(
                      color: Color(0xFF1769AA),
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 56,
              child: FilledButton.icon(
                onPressed: () => _openExam(context),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1769AA),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text(
                  'BUKA MARAWIS EXAM',
                  style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'MARAWIS SMP NEGERI 99 JAKARTA',
                style: TextStyle(
                  color: Color(0xFF8A9BAA),
                  fontSize: 10,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
