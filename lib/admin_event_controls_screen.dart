import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const marawisDeveloperId = 'c3ac5841-dd68-433c-a30b-8f2532a629a0';

class AdminEventControlsScreen extends StatefulWidget {
  const AdminEventControlsScreen({
    super.key,
    required this.role,
    required this.userId,
  });

  final String role;
  final String userId;

  @override
  State<AdminEventControlsScreen> createState() => _AdminEventControlsScreenState();
}

class _AdminEventControlsScreenState extends State<AdminEventControlsScreen> {
  final title = TextEditingController();
  final message = TextEditingController();

  String effect = 'spotlight';
  bool busy = false;
  bool loading = true;
  Map<String, dynamic>? active;
  String? loadError;
  bool initializedFromServer = false;
  Timer? timer;

  bool get developer => widget.userId == marawisDeveloperId;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    timer?.cancel();
    title.dispose();
    message.dispose();
    super.dispose();
  }

  void _notice(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _load() async {
    try {
      final row = await Supabase.instance.client
          .from('marawis_live_events')
          .select('is_active,event_title,event_message,effect_key,updated_at')
          .eq('id', 1)
          .maybeSingle();

      if (!mounted) return;
      setState(() {
        active = row;
        loadError = null;
        loading = false;
        if (!initializedFromServer && row != null && row['is_active'] == true) {
          if (title.text.isEmpty) {
            title.text = (row['event_title'] ?? '').toString();
          }
          if (message.text.isEmpty) {
            message.text = (row['event_message'] ?? '').toString();
          }
          final savedEffect = (row['effect_key'] ?? 'spotlight').toString();
          if (const ['spotlight', 'rainbow', 'xp_party', 'ma_rwi_giant']
              .contains(savedEffect)) {
            effect = savedEffect;
          }
        }
        initializedFromServer = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        loadError = error.toString();
        loading = false;
      });
    }
  }

  Future<void> _publish(bool on) async {
    if (!developer || busy) return;

    if (on) {
      if (title.text.trim().isEmpty || message.text.trim().isEmpty) {
        _notice('Isi judul dan pengumuman event terlebih dahulu.');
        return;
      }
      if (title.text.trim().length > 80 || message.text.trim().length > 500) {
        _notice('Judul maksimal 80 karakter dan pengumuman maksimal 500 karakter.');
        return;
      }
    }

    setState(() => busy = true);
    try {
      await Supabase.instance.client.from('marawis_live_events').upsert({
        'id': 1,
        'is_active': on,
        'event_title': on ? title.text.trim() : '',
        'event_message': on ? message.text.trim() : '',
        'effect_key': effect,
        'activated_by': widget.userId,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      await _load();
      if (!mounted) return;
      _notice(on
          ? 'Admin Abuse Event berhasil diaktifkan untuk seluruh anggota.'
          : 'Live event berhasil dihentikan.');
    } catch (error) {
      _notice('Server menolak perubahan: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _cycleCard(BuildContext context, bool night) {
    final theme = Theme.of(context);
    final color = night
        ? const Color(0xFF1B3543)
        : const Color(0xFFE8F4ED);
    final foreground = night
        ? const Color(0xFFE0EFF8)
        : const Color(0xFF193B30);
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: night
              ? const Color(0xFF345567)
              : const Color(0xFFD6E8DC),
        ),
      ),
      child: Row(
        children: [
          Icon(
            night ? Icons.nightlight_round : Icons.wb_sunny_rounded,
            size: 34,
            color: night
                ? const Color(0xFFB8D8FF)
                : const Color(0xFFE49A32),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  night ? 'Mode Malam' : 'Mode Siang',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  night
                      ? 'Dark Mode otomatis · 18.00–05.59 WIB'
                      : 'Light Mode otomatis · 06.00–17.59 WIB',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: foreground.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.autorenew_rounded, color: foreground),
        ],
      ),
    );
  }

  Widget _developerPanel(BuildContext context) {
    final theme = Theme.of(context);
    final isLive = active?['is_active'] == true;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.admin_panel_settings_rounded,
                  color: theme.colorScheme.primary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Admin Abuse Event',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(isLive ? 'LIVE' : 'OFFLINE'),
                backgroundColor: isLive
                    ? const Color(0xFF23845F).withValues(alpha: 0.14)
                    : theme.colorScheme.surfaceContainerHighest,
                side: BorderSide.none,
                labelStyle: TextStyle(
                  color: isLive
                      ? const Color(0xFF23845F)
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w900,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Event sementara yang diumumkan ke seluruh anggota. Hanya akun Developer yang dapat mengaktifkan atau menghentikannya.',
            style: theme.textTheme.bodySmall,
          ),
          if (loadError != null) ...[
            const SizedBox(height: 10),
            Text(
              'Status event belum dapat dimuat: $loadError',
              style: const TextStyle(color: Color(0xFFB94747)),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: loading ? null : _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            ),
          ],
          if (isLive) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Text(
                'SEDANG LIVE: ${active?['event_title'] ?? 'Event'}',
                style: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: title,
            enabled: !busy,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(color: theme.colorScheme.onSurface),
            decoration: const InputDecoration(
              labelText: 'Judul event',
              hintText: 'Contoh: Marawis Surprise Event',
            ),
          ),
          const SizedBox(height: 9),
          TextField(
            controller: message,
            enabled: !busy,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(color: theme.colorScheme.onSurface),
            decoration: const InputDecoration(
              labelText: 'Pengumuman event',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            value: effect,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tema visual event'),
            items: const [
              DropdownMenuItem(
                value: 'spotlight',
                child: Text('Spotlight — sorotan event'),
              ),
              DropdownMenuItem(
                value: 'rainbow',
                child: Text('Rainbow — warna pelangi'),
              ),
              DropdownMenuItem(
                value: 'xp_party',
                child: Text('XP Party — tema perayaan'),
              ),
              DropdownMenuItem(
                value: 'ma_rwi_giant',
                child: Text('Ma’rwi — maskot event'),
              ),
            ],
            onChanged: busy
                ? null
                : (value) {
                    if (value != null) setState(() => effect = value);
                  },
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: busy ? null : () => _publish(true),
              icon: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.celebration_rounded),
              label: Text(busy ? 'Menyimpan...' : 'AKTIFKAN EVENT'),
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: busy || !isLive ? null : () => _publish(false),
              icon: const Icon(Icons.stop_circle_outlined),
              label: const Text('HENTIKAN LIVE EVENT'),
            ),
          ),
          Text(
            'Perubahan dibaca anggota melalui dashboard. Pembatasan Developer juga diperiksa oleh kebijakan keamanan database.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jakartaNow = DateTime.now().toUtc().add(const Duration(hours: 7));
    final night = jakartaNow.hour >= 18 || jakartaNow.hour < 6;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Siklus & Live Event')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _cycleCard(context, night),
          const SizedBox(height: 10),
          Text(
            'Tema berlaku otomatis untuk seluruh tampilan aplikasi dan mengikuti zona waktu Asia/Jakarta (WIB). Desain siang tetap sama; saat malam warna antarmuka berubah menjadi gelap.',
            style: theme.textTheme.bodyMedium,
          ),
          if (developer) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                const Icon(Icons.lock_rounded, size: 16),
                const SizedBox(width: 7),
                Text(
                  'DEVELOPER EXCLUSIVE',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            if (loading && active == null)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              ),
            _developerPanel(context),
          ],
        ],
      ),
    );
  }
}
