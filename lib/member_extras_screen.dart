import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MemberExtrasScreen extends StatefulWidget {
  const MemberExtrasScreen({super.key, required this.role, required this.userId, required this.displayName});
  final String role, userId, displayName;
  @override State<MemberExtrasScreen> createState() => _MemberExtrasScreenState();
}
class _MemberExtrasScreenState extends State<MemberExtrasScreen> with SingleTickerProviderStateMixin {
  late final tabs = TabController(length: 2, vsync: this);
  final event = TextEditingController(), message = TextEditingController(), impression = TextEditingController();
  final reportTitle = TextEditingController();
  final picker = ImagePicker();
  final photos = <XFile>[];
  final dates = <DateTime?>[];
  int count = 2;
  bool busy = false;
  bool get admin => widget.role == 'pengurus' || widget.role == 'pembina';
  @override void dispose() { tabs.dispose(); event.dispose(); message.dispose(); impression.dispose(); reportTitle.dispose(); super.dispose(); }

  Future<void> send() async {
    if ([event.text, message.text, impression.text].any((s) => s.trim().isEmpty) || busy) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lengkapi semua kolom testimoni.'))); return;
    }
    setState(() => busy = true);
    try {
      await Supabase.instance.client.from('event_testimonials').insert({
        'user_id': widget.userId, 'member_name': widget.displayName,
        'event_name': event.text.trim(), 'message': message.text.trim(), 'impression': impression.text.trim(),
      });
      event.clear(); message.clear(); impression.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Testimoni terkirim dan menunggu tinjauan.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'))); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> choosePhotos() async {
    final picked = await picker.pickMultiImage(imageQuality: 88, limit: count);
    if (picked.isEmpty) return;
    setState(() { photos..clear()..addAll(picked.take(count)); dates..clear()..addAll(List<DateTime?>.filled(photos.length, DateTime.now())); });
  }
  Future<void> chooseDate(int i) async {
    final d = await showDatePicker(context: context, initialDate: dates[i] ?? DateTime.now(), firstDate: DateTime(2010), lastDate: DateTime(2100));
    if (d != null) setState(() => dates[i] = d);
  }
  Future<void> exportPdf() async {
    if (photos.length != count) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pilih tepat $count foto.'))); return; }
    final doc = pw.Document();
    final mascotData = await rootBundle.load('assets/images/marwi.webp');
    final mascot = pw.MemoryImage(mascotData.buffer.asUint8List());
    final imgs = <pw.MemoryImage>[];
    for (final p in photos) { imgs.add(pw.MemoryImage(await p.readAsBytes())); }
    doc.addPage(pw.Page(pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.all(25), build: (_) => pw.Container(
      color: PdfColor.fromHex('#FFF2E5'), padding: const pw.EdgeInsets.all(18),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.Container(color: PdfColor.fromHex('#E97824'), padding: const pw.EdgeInsets.all(18), child: pw.Row(children: [
          pw.SizedBox(width: 48, height: 48, child: pw.Image(mascot, fit: pw.BoxFit.contain)),
          pw.SizedBox(width: 12),
          pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('MARAWIS SMPN 99 JAKARTA', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 13)),
            pw.SizedBox(height: 5), pw.Text(reportTitle.text.trim().isEmpty ? 'DOKUMENTASI KEGIATAN' : reportTitle.text.trim().toUpperCase(), style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 17)),
          ])),
        ])),
        pw.SizedBox(height: 12),
        for (var i=0; i<imgs.length; i++) pw.Expanded(child: pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 8), padding: const pw.EdgeInsets.all(6),
          decoration: pw.BoxDecoration(color: PdfColors.white, border: pw.Border.all(color: PdfColor.fromHex('#E5B58E'))),
          child: pw.Column(children: [
            pw.Expanded(child: pw.Image(imgs[i], fit: pw.BoxFit.contain)),
            pw.Text('Foto ${i+1} • ${dates[i]?.day ?? DateTime.now().day}/${dates[i]?.month ?? DateTime.now().month}/${dates[i]?.year ?? DateTime.now().year}', style: const pw.TextStyle(fontSize: 9)),
          ]),
        )),
        pw.Text('SATU IRAMA • SATU TUJUAN', textAlign: pw.TextAlign.center, style: pw.TextStyle(color: PdfColor.fromHex('#A45A27'), fontWeight: pw.FontWeight.bold, fontSize: 9)),
      ]),
    )));
    await Printing.layoutPdf(onLayout: (_) async => doc.save(), name: 'Laporan_Marawis.pdf');
  }

  Widget panel(Widget child) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: Theme.of(context).dividerColor)), child: child);
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Karya & Testimoni')),
    body: Column(children: [
      Material(color: Theme.of(context).colorScheme.surface, child: TabBar(controller: tabs, labelColor: Theme.of(context).colorScheme.primary, unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant, tabs: const [Tab(icon: Icon(Icons.auto_awesome), text: 'Auto-Template'), Tab(icon: Icon(Icons.rate_review), text: 'Testimoni')])),
      Expanded(child: TabBarView(controller: tabs, children: [
        ListView(padding: const EdgeInsets.all(16), children: [panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Auto-Template Marawis', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const Text('Susun dokumentasi berdesain oranye dan ekspor ke PDF siap cetak.'),
          const SizedBox(height: 14), TextField(enabled: true, readOnly: false, style: TextStyle(color: Theme.of(context).colorScheme.onSurface), controller: reportTitle, decoration: const InputDecoration(labelText: 'Judul laporan / nama kegiatan', hintText: 'Contoh: Mabit Marawis 2026')), const SizedBox(height: 12), const Text('Jumlah foto', style: TextStyle(fontWeight: FontWeight.bold)),
          Wrap(spacing: 7, children: [2,3,4,5].map((n) => ChoiceChip(label: Text('$n foto'), selected: count==n, onSelected: (_) => setState(() { count=n; photos.clear(); dates.clear(); }))).toList()),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: choosePhotos, icon: const Icon(Icons.photo_library), label: Text('Pilih foto (${photos.length}/$count)'))),
          for (var i=0; i<photos.length; i++) ListTile(
            contentPadding: EdgeInsets.zero, leading: const CircleAvatar(child: Icon(Icons.photo_rounded)),
            title: Text('Foto ${i+1}'), subtitle: Text('${dates[i]?.day}/${dates[i]?.month}/${dates[i]?.year}'),
            trailing: IconButton(onPressed: () => chooseDate(i), icon: const Icon(Icons.calendar_month)),
          ),
          const SizedBox(height: 10), SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: exportPdf, icon: const Icon(Icons.picture_as_pdf), label: const Text('Buat PDF siap cetak'))),
          const SizedBox(height: 8), const Text('Foto diproses di perangkat, tidak diunggah ke server. PDF disimpan/dicetak melalui menu cetak perangkat.', style: TextStyle(fontSize: 11, color: Color(0xFF78877F))),
        ]))]),
        ListView(padding: const EdgeInsets.all(16), children: [
          panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Ceritakan pengalamanmu', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12), TextField(enabled: true, readOnly: false, style: TextStyle(color: Theme.of(context).colorScheme.onSurface), controller: event, decoration: const InputDecoration(labelText: 'Nama acara')),
            const SizedBox(height: 9), TextField(enabled: true, readOnly: false, style: TextStyle(color: Theme.of(context).colorScheme.onSurface), controller: message, minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'Pesan untuk Marawis')),
            const SizedBox(height: 9), TextField(enabled: true, readOnly: false, style: TextStyle(color: Theme.of(context).colorScheme.onSurface), controller: impression, minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'Kesan setelah acara')),
            const SizedBox(height: 12), SizedBox(width: double.infinity, child: FilledButton(onPressed: send, child: Text(busy ? 'Mengirim...' : 'Kirim testimoni'))),
          ])),
          const SizedBox(height: 16),
          panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Testimoni yang dipublikasikan', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: Supabase.instance.client.from('event_testimonials').select('member_name,event_name,message,impression,created_at').eq('status', 'approved').order('created_at', ascending: false).limit(20).then((v) => List<Map<String, dynamic>>.from(v)),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()));
                if (snap.hasError) return Text('Testimoni belum dapat dimuat: ${snap.error}');
                final rows = snap.data ?? [];
                if (rows.isEmpty) return const Text('Belum ada testimoni yang dipublikasikan.');
                return Column(children: rows.map((r) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(child: Icon(Icons.format_quote_rounded)),
                  title: Text('${r['member_name']} • ${r['event_name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${r['message']}\nKesan: ${r['impression']}'),
                )).toList());
              },
            ),
          ])),
          if (admin) ...[
            const SizedBox(height: 16), panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Moderasi testimoni', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
              FutureBuilder<List<Map<String,dynamic>>>(
                future: Supabase.instance.client.from('event_testimonials').select().order('created_at', ascending: false).limit(40).then((v) => List<Map<String,dynamic>>.from(v)),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (snap.hasError) return Text('Gagal memuat: ${snap.error}');
                  final rows=snap.data ?? [];
                  if (rows.isEmpty) return const Text('Belum ada testimoni.');
                  return Column(children: rows.map((r) => Container(
                    margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${r['member_name']} • ${r['event_name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text((r['message'] ?? '').toString(), style: TextStyle(color: Theme.of(context).colorScheme.onSurface)), Text((r['impression'] ?? '').toString(), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      Row(children: [
                        Text((r['status'] ?? 'pending').toString().toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        TextButton(onPressed: () async { await Supabase.instance.client.from('event_testimonials').update({'status':'approved'}).eq('id', r['id']); if (mounted) setState(() {}); }, child: const Text('Setujui')),
                        TextButton(onPressed: () async { await Supabase.instance.client.from('event_testimonials').update({'status':'rejected'}).eq('id', r['id']); if (mounted) setState(() {}); }, child: const Text('Tolak')),
                      ]),
                    ]),
                  )).toList());
                },
              ),
            ])),
          ],
        ]),
      ])),
    ]),
  );
}
