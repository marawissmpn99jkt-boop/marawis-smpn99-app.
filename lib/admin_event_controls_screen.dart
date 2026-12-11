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

  String effect = 'giant_mode';
  bool busy = false;
  bool loading = true;
  Map<String, dynamic>? active;
  String? loadError;
  bool initializedFromServer = false;

  bool get developer => widget.userId == marawisDeveloperId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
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
          final savedEffect = (row['effect_key'] ?? 'giant_mode').toString();
          if (const ['giant_mode', 'gravity_mode', 'rainbow_mode', 'meteor_shower']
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
              DropdownMenuItem(value: 'giant_mode', child: Text('Giant Mode — tampilan raksasa')),
              DropdownMenuItem(value: 'gravity_mode', child: Text('Gravity Mode — efek gravitasi')),
              DropdownMenuItem(value: 'rainbow_mode', child: Text('Rainbow Mode — warna dinamis')),
              DropdownMenuItem(value: 'meteor_shower', child: Text('Meteor Shower — hujan meteor visual')),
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
    if (!developer) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses Ditolak')),
        body: const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Admin Abuse hanya dapat dibuka oleh akun Founder/Developer.', textAlign: TextAlign.center),
        )),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Abuse Event')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (loading && active == null)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            ),
          _developerPanel(context),
          const SizedBox(height: 12),
          Text(
            'Empat mode visual akan disinkronkan ke dashboard seluruh anggota. Kontrol aktivasi tetap khusus Founder/Developer.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
