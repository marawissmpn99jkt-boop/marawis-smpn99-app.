import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MemberExtrasScreen extends StatefulWidget {
  const MemberExtrasScreen({
    super.key,
    required this.role,
    required this.userId,
    required this.displayName,
  });

  final String role;
  final String userId;
  final String displayName;

  @override
  State<MemberExtrasScreen> createState() => _MemberExtrasScreenState();
}

class _MemberExtrasScreenState extends State<MemberExtrasScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(length: 2, vsync: this);
  final event = TextEditingController();
  final message = TextEditingController();
  final impression = TextEditingController();
  final reportTitle = TextEditingController();
  final picker = ImagePicker();
  final photos = <XFile>[];
  final dates = <DateTime?>[];
  final Set<String> moderating = <String>{};

  int count = 2;
  bool sending = false;
  bool exporting = false;

  bool get admin => const ['pengurus', 'pembina']
      .contains(widget.role.trim().toLowerCase());

  late Future<List<Map<String, dynamic>>> _myTestimonialsFuture;
  late Future<List<Map<String, dynamic>>> _approvedTestimonialsFuture;
  Future<List<Map<String, dynamic>>>? _moderationFuture;

  @override
  void initState() {
    super.initState();
    _refreshTestimonials();
  }

  Future<List<Map<String, dynamic>>> _testimonialQuery(Future<dynamic> query) async {
    final rows = await query;
    return List<Map<String, dynamic>>.from(rows as List);
  }

  void _refreshTestimonials() {
    final client = Supabase.instance.client;
    _myTestimonialsFuture = _testimonialQuery(
      client.from('event_testimonials')
          .select('id,event_name,status,created_at')
          .eq('user_id', widget.userId)
          .order('created_at', ascending: false)
          .limit(10),
    );
    _approvedTestimonialsFuture = _testimonialQuery(
      client.from('event_testimonials')
          .select('member_name,event_name,message,impression,created_at')
          .eq('status', 'approved')
          .order('created_at', ascending: false)
          .limit(20),
    );
    _moderationFuture = admin
        ? _testimonialQuery(
            client.from('event_testimonials')
                .select('id,user_id,member_name,event_name,message,impression,status,created_at')
                .order('created_at', ascending: false)
                .limit(40),
          )
        : null;
  }

  @override
  void dispose() {
    tabs.dispose();
    event.dispose();
    message.dispose();
    impression.dispose();
    reportTitle.dispose();
    super.dispose();
  }

  void _notice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> send() async {
    if (sending) return;
    if (widget.userId.isEmpty ||
        event.text.trim().isEmpty ||
        message.text.trim().isEmpty ||
        impression.text.trim().isEmpty) {
      _notice('Nama acara, pesan, dan kesan wajib diisi.');
      return;
    }

    setState(() => sending = true);
    try {
      await Supabase.instance.client
          .from('event_testimonials')
          .insert({
            'user_id': widget.userId,
            'member_name': widget.displayName.trim().isEmpty
                ? 'Anggota Marawis'
                : widget.displayName.trim(),
            'event_name': event.text.trim(),
            'message': message.text.trim(),
            'impression': impression.text.trim(),
          })
          .select('id')
          .single();

      event.clear();
      message.clear();
      impression.clear();
      if (!mounted) return;
      setState(_refreshTestimonials);
      _notice('Testimoni berhasil dikirim dan menunggu persetujuan Pengurus/Pembina.');
    } catch (e) {
      _notice('Testimoni gagal dikirim: $e');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _moderate(Map<String, dynamic> row, String status) async {
    final id = row['id'].toString();
    if (moderating.contains(id)) return;
    setState(() => moderating.add(id));
    try {
      final updated = await Supabase.instance.client
          .from('event_testimonials')
          .update({'status': status})
          .eq('id', row['id'])
          .select('id')
          .maybeSingle();
      if (updated == null) {
        throw Exception('Data tidak berubah. Periksa hak akses Pengurus/Pembina.');
      }
      if (mounted) setState(_refreshTestimonials);
      _notice(status == 'approved'
          ? 'Testimoni disetujui dan dipublikasikan.'
          : 'Testimoni ditolak.');
    } catch (e) {
      _notice('Moderasi gagal: $e');
    } finally {
      if (mounted) setState(() => moderating.remove(id));
    }
  }

  Future<void> choosePhotos() async {
    if (exporting) return;
    try {
      final picked = await picker.pickMultiImage(
        imageQuality: 88,
        limit: count,
      );
      if (!mounted || picked.isEmpty) return;
      setState(() {
        photos
          ..clear()
          ..addAll(picked.take(count));
        dates
          ..clear()
          ..addAll(List<DateTime?>.filled(photos.length, DateTime.now()));
      });
      if (picked.length < count) {
        _notice('Kamu memilih ${picked.length} foto. Pilih tepat $count foto untuk membuat PDF.');
      }
    } catch (e) {
      _notice('Galeri tidak dapat dibuka: $e');
    }
  }

  Future<void> chooseDate(int index) async {
    final initial = dates[index] ?? DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2010),
      lastDate: DateTime(2100),
    );
    if (selected != null && mounted) {
      setState(() => dates[index] = selected);
    }
  }

  Future<void> exportPdf() async {
    if (exporting) return;
    if (photos.length != count) {
      _notice('Pilih tepat $count foto terlebih dahulu.');
      return;
    }

    setState(() => exporting = true);
    try {
      final mascotData = await rootBundle.load('assets/images/marwi.webp');
      final mascot = pw.MemoryImage(mascotData.buffer.asUint8List());
      final images = <pw.MemoryImage>[];
      for (final photo in photos) {
        images.add(pw.MemoryImage(await photo.readAsBytes()));
      }

      final doc = pw.Document();
      final title = reportTitle.text.trim().isEmpty
          ? 'DOKUMENTASI KEGIATAN'
          : reportTitle.text.trim().toUpperCase();

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(25),
          build: (_) => pw.Container(
            color: PdfColor.fromHex('#FFF2E5'),
            padding: const pw.EdgeInsets.all(18),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Container(
                  color: PdfColor.fromHex('#E97824'),
                  padding: const pw.EdgeInsets.all(18),
                  child: pw.Row(
                    children: [
                      pw.SizedBox(
                        width: 48,
                        height: 48,
                        child: pw.Image(mascot, fit: pw.BoxFit.contain),
                      ),
                      pw.SizedBox(width: 12),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'MARAWIS SMPN 99 JAKARTA',
                              style: pw.TextStyle(
                                color: PdfColors.white,
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              title,
                              maxLines: 2,
                              style: pw.TextStyle(
                                color: PdfColors.white,
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                for (var i = 0; i < images.length; i++)
                  pw.Expanded(
                    child: pw.Container(
                      margin: const pw.EdgeInsets.only(bottom: 8),
                      padding: const pw.EdgeInsets.all(6),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        border: pw.Border.all(
                          color: PdfColor.fromHex('#E5B58E'),
                        ),
                      ),
                      child: pw.Column(
                        children: [
                          pw.Expanded(
                            child: pw.Image(
                              images[i],
                              fit: pw.BoxFit.contain,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            'Foto ${i + 1} • ${(dates[i] ?? DateTime.now()).day}/${(dates[i] ?? DateTime.now()).month}/${(dates[i] ?? DateTime.now()).year}',
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                        ],
                      ),
                    ),
                  ),
                pw.SizedBox(height: 5),
                pw.Text(
                  'SATU IRAMA • SATU TUJUAN',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#A45A27'),
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final bytes = await doc.save();
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'Laporan_Marawis.pdf',
      );
      _notice('PDF berhasil disiapkan. Simpan atau cetak melalui menu perangkat.');
    } catch (e) {
      _notice('PDF gagal dibuat: $e');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Widget panel(Widget child) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String text) => Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
      );

  Widget _statusChip(String status) {
    final approved = status == 'approved';
    final rejected = status == 'rejected';
    final color = approved
        ? const Color(0xFF23845F)
        : rejected
            ? const Color(0xFFB94747)
            : const Color(0xFFB7791F);
    final label = approved
        ? 'DITERBITKAN'
        : rejected
            ? 'DITOLAK'
            : 'MENUNGGU TINJAUAN';
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(
        label,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
      ),
      side: BorderSide.none,
      backgroundColor: color.withValues(alpha: 0.14),
      labelStyle: TextStyle(color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Karya & Testimoni')),
      body: Column(
        children: [
          Material(
            color: theme.colorScheme.surface,
            child: TabBar(
              controller: tabs,
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              tabs: const [
                Tab(icon: Icon(Icons.auto_awesome), text: 'Auto-Template'),
                Tab(icon: Icon(Icons.rate_review), text: 'Testimoni'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: tabs,
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    panel(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Auto-Template Marawis'),
                          const SizedBox(height: 5),
                          Text(
                            'Susun dokumentasi kegiatan dengan desain Marawis dan ekspor menjadi PDF A4.',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: reportTitle,
                            enabled: !exporting,
                            maxLength: 90,
                            textCapitalization: TextCapitalization.sentences,
                            style: TextStyle(color: theme.colorScheme.onSurface),
                            decoration: const InputDecoration(
                              labelText: 'Judul laporan / nama kegiatan',
                              hintText: 'Contoh: Mabit Marawis 2026',
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Jumlah foto',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 7,
                            children: [2, 3, 4, 5]
                                .map(
                                  (number) => ChoiceChip(
                                    label: Text('$number foto'),
                                    selected: count == number,
                                    onSelected: exporting
                                        ? null
                                        : (_) => setState(() {
                                              count = number;
                                              photos.clear();
                                              dates.clear();
                                            }),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: exporting ? null : choosePhotos,
                              icon: const Icon(Icons.photo_library),
                              label: Text('Pilih foto (${photos.length}/$count)'),
                            ),
                          ),
                          for (var i = 0; i < photos.length; i++)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const CircleAvatar(
                                child: Icon(Icons.photo_rounded),
                              ),
                              title: Text('Foto ${i + 1}'),
                              subtitle: Text(
                                '${dates[i]?.day ?? '-'} / ${dates[i]?.month ?? '-'} / ${dates[i]?.year ?? '-'}',
                              ),
                              trailing: IconButton(
                                tooltip: 'Ubah tanggal foto',
                                onPressed: exporting ? null : () => chooseDate(i),
                                icon: const Icon(Icons.calendar_month),
                              ),
                            ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: exporting ? null : exportPdf,
                              icon: exporting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.picture_as_pdf),
                              label: Text(
                                exporting ? 'Membuat PDF...' : 'Buat PDF siap cetak',
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Foto diproses di perangkat dan tidak diunggah ke server. Setelah PDF dibuat, pilih simpan atau cetak dari menu perangkat.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    panel(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Ceritakan pengalamanmu'),
                          const SizedBox(height: 12),
                          TextField(
                            controller: event,
                            enabled: !sending,
                            maxLength: 100,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(color: theme.colorScheme.onSurface),
                            decoration: const InputDecoration(
                              labelText: 'Nama acara',
                              hintText: 'Contoh: Mabit Marawis',
                            ),
                          ),
                          const SizedBox(height: 9),
                          TextField(
                            controller: message,
                            enabled: !sending,
                            minLines: 3,
                            maxLines: 5,
                            maxLength: 1000,
                            textCapitalization: TextCapitalization.sentences,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            style: TextStyle(color: theme.colorScheme.onSurface),
                            decoration: const InputDecoration(
                              labelText: 'Pesan untuk Marawis',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 9),
                          TextField(
                            controller: impression,
                            enabled: !sending,
                            minLines: 3,
                            maxLines: 5,
                            maxLength: 1000,
                            textCapitalization: TextCapitalization.sentences,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            style: TextStyle(color: theme.colorScheme.onSurface),
                            decoration: const InputDecoration(
                              labelText: 'Kesan setelah acara',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: sending ? null : send,
                              icon: sending
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.send_rounded),
                              label: Text(
                                sending ? 'Mengirim...' : 'Kirim testimoni',
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Testimoni akan tampil ke anggota lain setelah disetujui Pengurus/Pembina.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    panel(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Status testimoni saya'),
                          FutureBuilder<List<Map<String, dynamic>>>(
                            future: Supabase.instance.client
                                .from('event_testimonials')
                                .select('id,event_name,status,created_at')
                                .eq('user_id', widget.userId)
                                .order('created_at', ascending: false)
                                .limit(10)
                                .then((rows) => List<Map<String, dynamic>>.from(rows)),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              if (snapshot.hasError) {
                                return Text('Status belum dapat dimuat: ${snapshot.error}');
                              }
                              final rows = snapshot.data ?? [];
                              if (rows.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text('Kamu belum mengirim testimoni.'),
                                );
                              }
                              return Column(
                                children: rows.map((row) {
                                  final status = (row['status'] ?? 'pending').toString();
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text((row['event_name'] ?? 'Acara').toString()),
                                    subtitle: Text(
                                      DateTime.tryParse(row['created_at']?.toString() ?? '')
                                              ?.toLocal()
                                              .toString()
                                              .split('.')
                                              .first ??
                                          '',
                                    ),
                                    trailing: _statusChip(status),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    panel(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('Testimoni yang dipublikasikan'),
                          FutureBuilder<List<Map<String, dynamic>>>(
                            future: Supabase.instance.client
                                .from('event_testimonials')
                                .select('member_name,event_name,message,impression,created_at')
                                .eq('status', 'approved')
                                .order('created_at', ascending: false)
                                .limit(20)
                                .then((rows) => List<Map<String, dynamic>>.from(rows)),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Center(child: CircularProgressIndicator()),
                                );
                              }
                              if (snapshot.hasError) {
                                return Text('Testimoni belum dapat dimuat: ${snapshot.error}');
                              }
                              final rows = snapshot.data ?? [];
                              if (rows.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text('Belum ada testimoni yang dipublikasikan.'),
                                );
                              }
                              return Column(
                                children: rows.map((row) {
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const CircleAvatar(
                                      child: Icon(Icons.format_quote_rounded),
                                    ),
                                    title: Text(
                                      '${row['member_name']} • ${row['event_name']}',
                                      style: const TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                    subtitle: Text(
                                      '${row['message']}\nKesan: ${row['impression']}',
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    if (admin) ...[
                      const SizedBox(height: 16),
                      panel(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle('Moderasi testimoni'),
                            FutureBuilder<List<Map<String, dynamic>>>(
                              future: _moderationFuture!,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: Center(child: CircularProgressIndicator()),
                                  );
                                }
                                if (snapshot.hasError) {
                                  return Text('Gagal memuat moderasi: ${snapshot.error}');
                                }
                                final rows = snapshot.data ?? [];
                                if (rows.isEmpty) {
                                  return const Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Text('Belum ada testimoni masuk.'),
                                  );
                                }
                                return Column(
                                  children: rows.map((row) {
                                    final id = row['id'].toString();
                                    final isBusy = moderating.contains(id);
                                    final status = (row['status'] ?? 'pending').toString();
                                    return Container(
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(top: 10),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: theme.dividerColor),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${row['member_name']} • ${row['event_name']}',
                                            style: const TextStyle(fontWeight: FontWeight.w800),
                                          ),
                                          const SizedBox(height: 6),
                                          Text((row['message'] ?? '').toString()),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Kesan: ${row['impression'] ?? ''}',
                                            style: theme.textTheme.bodyMedium,
                                          ),
                                          const SizedBox(height: 5),
                                          Row(
                                            children: [
                                              _statusChip(status),
                                              const Spacer(),
                                              if (status == 'pending') ...[
                                                TextButton(
                                                  onPressed: isBusy
                                                      ? null
                                                      : () => _moderate(row, 'rejected'),
                                                  child: const Text('Tolak'),
                                                ),
                                                FilledButton.tonal(
                                                  onPressed: isBusy
                                                      ? null
                                                      : () => _moderate(row, 'approved'),
                                                  child: isBusy
                                                      ? const SizedBox(
                                                          width: 16,
                                                          height: 16,
                                                          child: CircularProgressIndicator(strokeWidth: 2),
                                                        )
                                                      : const Text('Setujui'),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
