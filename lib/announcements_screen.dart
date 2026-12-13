import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, required this.role});
  final String role;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  final _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _future;
  bool _busy = false;

  bool get _isAdmin => widget.role == 'pengurus' || widget.role == 'pembina';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await _client
        .from('announcements')
        .select('id,title,body,audience,is_published,created_at,created_by,media_url,media_type')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  void _refresh() => setState(() => _future = _load());

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _openEditor({Map<String, dynamic>? item}) async {
    final title = TextEditingController(text: item?['title']?.toString() ?? '');
    final body = TextEditingController(text: item?['body']?.toString() ?? '');
    String audience = (item?['audience'] ?? 'all').toString();
    bool published = (item?['is_published'] ?? true) == true;
    PlatformFile? selectedMedia;
    bool removeMedia = false;
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: EdgeInsets.fromLTRB(20, 22, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          decoration: const BoxDecoration(
            color: Color(0xFFF7FAF8),
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(item == null ? 'Buat pengumuman' : 'Edit pengumuman',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 18),
                  const Text('Judul', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 7),
                  TextFormField(
                    controller: title,
                    maxLength: 100,
                    decoration: _decoration('Contoh: Jadwal latihan pekan ini'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Judul wajib diisi.' : null,
                  ),
                  const SizedBox(height: 10),
                  const Text('Isi pengumuman', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 7),
                  TextFormField(
                    controller: body,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 3000,
                    decoration: _decoration('Tulis informasi dengan jelas...'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Isi pengumuman wajib diisi.' : null,
                  ),
                  const SizedBox(height: 10),
                  const Text('Foto / video (opsional)', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 7),
                  if (selectedMedia != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF5EF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(children: [
                        Icon(
                          (selectedMedia!.extension ?? '').toLowerCase() == 'mp4' ||
                                  (selectedMedia!.extension ?? '').toLowerCase() == 'mov' ||
                                  (selectedMedia!.extension ?? '').toLowerCase() == 'webm'
                              ? Icons.videocam_rounded
                              : Icons.image_rounded,
                          color: const Color(0xFF167D68),
                        ),
                        const SizedBox(width: 9),
                        Expanded(child: Text(selectedMedia!.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        IconButton(
                          onPressed: () => setSheetState(() => selectedMedia = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ]),
                    )
                  else if (!removeMedia && (item?['media_url'] != null))
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _AnnouncementMedia(
                          url: item!['media_url'].toString(),
                          type: (item['media_type'] ?? 'image').toString(),
                        ),
                        TextButton.icon(
                          onPressed: () => setSheetState(() => removeMedia = true),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Hapus media saat disimpan'),
                        ),
                      ],
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.media,
                            allowMultiple: false,
                            withData: true,
                          );
                          if (result == null || result.files.isEmpty) return;
                          final file = result.files.single;
                          if (file.size > 50 * 1024 * 1024) {
                            _message('Ukuran media maksimal 50 MB.');
                            return;
                          }
                          if (file.bytes == null) {
                            _message('File tidak dapat dibaca. Coba pilih ulang.');
                            return;
                          }
                          setSheetState(() {
                            selectedMedia = file;
                            removeMedia = false;
                          });
                        } catch (e) {
                          _message('Gagal memilih media: $e');
                        }
                      },
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('Pilih foto atau video'),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Format foto JPG, PNG, WEBP, GIF; video MP4, MOV, WEBM. Maksimal 50 MB.',
                    style: TextStyle(color: Color(0xFF78877F), fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  const Text('Ditujukan kepada', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<String>(
                    initialValue: audience,
                    decoration: _decoration('Pilih audiens'),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Semua anggota')),
                      DropdownMenuItem(value: 'anggota', child: Text('Anggota saja')),
                      DropdownMenuItem(value: 'admin', child: Text('Pengurus & Pembina')),
                    ],
                    onChanged: (v) { if (v != null) setSheetState(() => audience = v); },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Terbitkan sekarang', style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Matikan untuk menyimpan sebagai draft'),
                    value: published,
                    onChanged: (v) => setSheetState(() => published = v),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _busy ? null : () async {
                        if (!formKey.currentState!.validate()) return;
                        setState(() => _busy = true);
                        try {
                          String? mediaUrl = item?['media_url']?.toString();
                          String? mediaType = item?['media_type']?.toString();
                          if (removeMedia) {
                            mediaUrl = null;
                            mediaType = null;
                          }
                          if (selectedMedia != null) {
                            final extension = (selectedMedia!.extension ?? '').toLowerCase();
                            const imageExtensions = ['jpg', 'jpeg', 'png', 'webp', 'gif'];
                            const videoExtensions = ['mp4', 'mov', 'webm'];
                            if (!imageExtensions.contains(extension) && !videoExtensions.contains(extension)) {
                              throw Exception('Format file tidak didukung.');
                            }
                            mediaType = videoExtensions.contains(extension) ? 'video' : 'image';
                            final contentType = switch (extension) {
                              'jpg' || 'jpeg' => 'image/jpeg',
                              'png' => 'image/png',
                              'webp' => 'image/webp',
                              'gif' => 'image/gif',
                              'mp4' => 'video/mp4',
                              'mov' => 'video/quicktime',
                              'webm' => 'video/webm',
                              _ => 'application/octet-stream',
                            };
                            final path = 'announcements/${DateTime.now().microsecondsSinceEpoch}.$extension';
                            await _client.storage.from('announcement-media').uploadBinary(
                              path,
                              selectedMedia!.bytes!,
                              fileOptions: FileOptions(contentType: contentType, upsert: false),
                            );
                            mediaUrl = _client.storage.from('announcement-media').getPublicUrl(path);
                          }
                          final data = <String, dynamic>{
                            'title': title.text.trim(),
                            'body': body.text.trim(),
                            'audience': audience,
                            'is_published': published,
                            'media_url': mediaUrl,
                            'media_type': mediaType,
                            'updated_at': DateTime.now().toUtc().toIso8601String(),
                          };
                          late final int announcementId;
                          if (item == null) {
                            data['created_by'] = _client.auth.currentUser!.id;
                            final saved = await _client
                                .from('announcements')
                                .insert(data)
                                .select('id')
                                .single();
                            announcementId = (saved['id'] as num).toInt();
                          } else {
                            await _client
                                .from('announcements')
                                .update(data)
                                .eq('id', item['id']);
                            announcementId = (item['id'] as num).toInt();
                          }
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                          _refresh();
                          _message(item == null
                              ? 'Pengumuman berhasil dibuat.'
                              : 'Pengumuman berhasil diperbarui.');

                          if (published) {
                            try {
                              final sent = await _sendAnnouncementNotifications(
                                announcementId,
                                data['title'] as String,
                                data['body'] as String,
                                audience,
                              );
                              if (sent > 0) {
                                _message('Notifikasi pengumuman dikirim ke $sent akun.');
                              }
                            } catch (notificationError) {
                              _message(
                                'Pengumuman tersimpan, tetapi notifikasi gagal dikirim: $notificationError',
                              );
                            }
                          }
                        } catch (e) {
                          _message('Gagal menyimpan pengumuman: $e');
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
                      child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Simpan pengumuman', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    title.dispose();
    body.dispose();
  }

  Future<int> _sendAnnouncementNotifications(
    int announcementId,
    String title,
    String body,
    String audience,
  ) async {
    final profiles = await _client.from('profiles').select('id,role');
    final recipients = List<Map<String, dynamic>>.from(profiles).where((profile) {
      final role = profile['role']?.toString() ?? 'anggota';
      if (audience == 'anggota') return role == 'anggota';
      if (audience == 'admin') return role == 'pengurus' || role == 'pembina';
      return true;
    }).toList();

    if (recipients.isEmpty) return 0;

    final existingRows = await _client
        .from('notifications')
        .select('user_id')
        .eq('related_type', 'announcement')
        .eq('related_id', announcementId);
    final alreadyNotified = List<Map<String, dynamic>>.from(existingRows)
        .map((row) => row['user_id'].toString())
        .toSet();

    final newRows = recipients
        .where((profile) => !alreadyNotified.contains(profile['id'].toString()))
        .map((profile) => <String, dynamic>{
              'user_id': profile['id'],
              'title': 'Pengumuman: $title',
              'body': body,
              'related_type': 'announcement',
              'related_id': announcementId,
            })
        .toList();

    if (newRows.isEmpty) return 0;
    await _client.from('notifications').insert(newRows);
    return newRows.length;
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus pengumuman?'),
        content: Text('“${item['title']}” akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await _client.from('announcements').delete().eq('id', item['id']);
      _refresh();
      _message('Pengumuman berhasil dihapus.');
    } catch (e) {
      _message('Gagal menghapus: $e');
    }
  }

  String _audienceLabel(String value) {
    switch (value) {
      case 'anggota': return 'Anggota';
      case 'admin': return 'Pengurus & Pembina';
      default: return 'Semua anggota';
    }
  }

  String _dateLabel(dynamic raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${date.day} ${months[date.month - 1]} ${date.year} • ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE4EBE6))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE4EBE6))),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengumuman'),
        actions: [
          IconButton(onPressed: _refresh, tooltip: 'Muat ulang', icon: const Icon(Icons.refresh_rounded)),
          if (_isAdmin) IconButton(onPressed: () => _openEditor(), tooltip: 'Buat pengumuman', icon: const Icon(Icons.add_circle_outline_rounded)),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openEditor(),
              backgroundColor: const Color(0xFF167D68),
              foregroundColor: Colors.white,
              elevation: 2,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Buat pengumuman', style: TextStyle(fontWeight: FontWeight.w800)),
            )
          : null,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Belum bisa memuat pengumuman',
              subtitle: 'Periksa koneksi internet, lalu coba muat ulang.',
              action: FilledButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded), label: const Text('Coba lagi')),
            );
          }

          final items = snapshot.data ?? [];
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF176F5D), Color(0xFF249477)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: const [
                      BoxShadow(color: Color(0x20167D68), blurRadius: 20, offset: Offset(0, 9)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('MARAWIS • OFFICIAL UPDATE', style: TextStyle(color: Color(0xFFD7F1E7), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                            const SizedBox(height: 9),
                            const Text('Informasi terbaru\nuntuk keluarga Marawis.', style: TextStyle(color: Colors.white, fontSize: 20, height: 1.18, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 7),
                            Text(_isAdmin ? 'Bagikan kabar, agenda, dan pengumuman resmi.' : 'Ikuti kabar, agenda, dan informasi resmi organisasi.', style: const TextStyle(color: Color(0xFFE4F5ED), fontSize: 12, height: 1.45)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(width: 55, height: 55, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.campaign_rounded, color: Colors.white, size: 29)),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    const Expanded(child: Text('Update terbaru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF193B30)))),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFEAF5EF), borderRadius: BorderRadius.circular(30)), child: Text('${items.length} info', style: const TextStyle(color: Color(0xFF167D68), fontSize: 10, fontWeight: FontWeight.w900))),
                  ],
                ),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFE5EEE8))),
                    child: Column(
                      children: [
                        Container(width: 62, height: 62, decoration: BoxDecoration(color: const Color(0xFFEAF5EF), borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.campaign_outlined, size: 30, color: Color(0xFF167D68))),
                        const SizedBox(height: 14),
                        const Text('Belum ada pengumuman', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF193B30))),
                        const SizedBox(height: 6),
                        Text(_isAdmin ? 'Buat pengumuman pertama untuk anggota Marawis.' : 'Pengumuman dari pengurus akan muncul di sini.', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF7A8981), fontSize: 12, height: 1.5)),
                        if (_isAdmin) ...[
                          const SizedBox(height: 14),
                          FilledButton.icon(onPressed: () => _openEditor(), icon: const Icon(Icons.add_rounded), label: const Text('Buat pengumuman')),
                        ],
                      ],
                    ),
                  )
                else
                  ...items.map((item) {
                    final published = item['is_published'] == true;
                    final isAchievement = item['title'].toString().startsWith('🎉 Pencapaian:');
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: isAchievement ? const Color(0xFFE8D49A) : const Color(0xFFE5EEE8)),
                        boxShadow: const [BoxShadow(color: Color(0x080E4939), blurRadius: 14, offset: Offset(0, 4))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(width: 42, height: 42, decoration: BoxDecoration(color: isAchievement ? const Color(0xFFFFF4D8) : const Color(0xFFEAF5EF), borderRadius: BorderRadius.circular(15)), child: Icon(isAchievement ? Icons.workspace_premium_rounded : Icons.campaign_rounded, color: isAchievement ? const Color(0xFFB78A32) : const Color(0xFF167D68))),
                              const SizedBox(width: 11),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(isAchievement ? 'PENCAPAIAN ANGGOTA' : _audienceLabel(item['audience'].toString()), style: TextStyle(color: isAchievement ? const Color(0xFFB78A32) : const Color(0xFF167D68), fontSize: 11, fontWeight: FontWeight.w900)),
                                const SizedBox(height: 3),
                                Text(_dateLabel(item['created_at']), style: const TextStyle(color: Color(0xFF87938C), fontSize: 10)),
                              ])),
                              if (!published) Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFFFF4E5), borderRadius: BorderRadius.circular(20)), child: const Text('DRAFT', style: TextStyle(color: Color(0xFF9A6A24), fontSize: 9, fontWeight: FontWeight.w900))),
                              if (_isAdmin) PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'edit') _openEditor(item: item);
                                  if (v == 'delete') _delete(item);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(item['title'].toString(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF193B30))),
                          const SizedBox(height: 7),
                          Text(item['body'].toString(), style: const TextStyle(color: Color(0xFF56645C), fontSize: 13, height: 1.55)),
                          if (item['media_url'] != null) ...[
                            const SizedBox(height: 13),
                            _AnnouncementMedia(url: item['media_url'].toString(), type: (item['media_type'] ?? 'image').toString()),
                          ],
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
}

class _AnnouncementMedia extends StatefulWidget {
  const _AnnouncementMedia({required this.url, required this.type});
  final String url;
  final String type;

  @override
  State<_AnnouncementMedia> createState() => _AnnouncementMediaState();
}

class _AnnouncementMediaState extends State<_AnnouncementMedia> {
  VideoPlayerController? _controller;
  bool _videoError = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  @override
  void didUpdateWidget(covariant _AnnouncementMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.type != widget.type) {
      _controller?.dispose();
      _controller = null;
      _videoError = false;
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    if (widget.type != 'video') return;
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    try {
      await controller.initialize();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _videoError = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.type != 'video') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          widget.url,
          width: double.infinity,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : const SizedBox(height: 170, child: Center(child: CircularProgressIndicator())),
          errorBuilder: (_, __, ___) => const SizedBox(
            height: 120,
            child: Center(child: Icon(Icons.broken_image_outlined, size: 36)),
          ),
        ),
      );
    }
    final controller = _controller;
    if (_videoError) {
      return const SizedBox(
        height: 130,
        child: Center(child: Text('Video tidak dapat diputar.')),
      );
    }
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(controller),
            IconButton.filled(
              onPressed: () {
                setState(() {
                  controller.value.isPlaying ? controller.pause() : controller.play();
                });
              },
              icon: Icon(
                controller.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 34,
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 4,
              child: VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: Color(0xFF167D68),
                  bufferedColor: Colors.white54,
                  backgroundColor: Colors.white24,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: const Color(0xFF167D68)),
        const SizedBox(height: 14),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 7),
        Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF78877F), height: 1.5)),
        if (action != null) ...[const SizedBox(height: 14), action!],
      ]),
    ),
  );
}
