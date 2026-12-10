import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const marawisDeveloperId = 'c3ac5841-dd68-433c-a30b-8f2532a629a0';

class AdminEventControlsScreen extends StatefulWidget {
  const AdminEventControlsScreen({super.key, required this.role, required this.userId});
  final String role, userId;
  @override State<AdminEventControlsScreen> createState() => _AdminEventControlsScreenState();
}
class _AdminEventControlsScreenState extends State<AdminEventControlsScreen> {
  final title = TextEditingController(), message = TextEditingController();
  String effect = 'spotlight';
  bool busy = false;
  Map<String,dynamic>? active;
  Timer? timer;
  bool get developer => widget.userId == marawisDeveloperId;
  @override void initState() { super.initState(); _load(); timer=Timer.periodic(const Duration(seconds: 15), (_) => _load()); }
  @override void dispose() { timer?.cancel(); title.dispose(); message.dispose(); super.dispose(); }
  Future<void> _load() async {
    try {
      final row=await Supabase.instance.client.from('marawis_live_events').select().eq('id',1).maybeSingle();
      if (mounted) setState(() => active=row);
    } catch (_) {}
  }
  Future<void> _publish(bool on) async {
    if (!developer || busy) return;
    if (on && (title.text.trim().isEmpty || message.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Isi judul dan pengumuman event terlebih dahulu.'))); return;
    }
    setState(() => busy=true);
    try {
      await Supabase.instance.client.from('marawis_live_events').upsert({
        'id':1, 'is_active':on, 'event_title':on ? title.text.trim() : '',
        'event_message':on ? message.text.trim() : '', 'effect_key':effect,
        'activated_by':widget.userId, 'updated_at':DateTime.now().toUtc().toIso8601String(),
      });
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(on ? 'Admin Abuse Event diaktifkan.' : 'Live event dihentikan.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Server menolak perubahan: $e')));
    } finally { if (mounted) setState(() => busy=false); }
  }
  @override Widget build(BuildContext context) {
    final isAdmin=widget.role=='pengurus'||widget.role=='pembina';
    final night=DateTime.now().hour>=18 || DateTime.now().hour<6;
    return Scaffold(
      appBar: AppBar(title: const Text('Siklus & Live Event')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(
          color: night ? const Color(0xFF142C3B) : const Color(0xFFE8F4ED), borderRadius: BorderRadius.circular(19)),
          child: Row(children: [
            Icon(night ? Icons.nightlight_round : Icons.wb_sunny_rounded, size: 34, color: night ? const Color(0xFFB8D8FF) : const Color(0xFFE49A32)),
            const SizedBox(width: 13), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(night ? 'Mode Malam' : 'Mode Siang', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: night ? Colors.white : const Color(0xFF193B30))),
              Text(night ? 'Siklus otomatis aktif · 18.00–05.59 WIB' : 'Siklus otomatis aktif · 06.00–17.59 WIB', style: TextStyle(fontSize: 11, color: night ? const Color(0xFFD4E5F4) : const Color(0xFF64766C))),
            ])),
          ]),
        ),
        const SizedBox(height: 10),
        const Text('Siklus tema berlaku untuk seluruh anggota yang login. Tampilan siang/malam mengikuti waktu WIB secara otomatis.'),
        if (developer) ...[
          const SizedBox(height: 20),
          const Text('DEVELOPER EXCLUSIVE', style: TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w900, color: Color(0xFFB66A2C))),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE8DFD6))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Admin Abuse Event', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const Text('Aktifkan kejutan visual dan pengumuman event sementara untuk seluruh pengguna. Akses dikunci lagi oleh RLS di database.', style: TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF78877F))),
            const SizedBox(height: 12),
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Judul event')),
            const SizedBox(height: 9), TextField(controller: message, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Pengumuman event')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(value: effect, decoration: const InputDecoration(labelText: 'Efek event'), items: const [
              DropdownMenuItem(value:'spotlight', child:Text('Spotlight & sorotan')),
              DropdownMenuItem(value:'rainbow', child:Text('Rainbow mode')),
              DropdownMenuItem(value:'xp_party', child:Text('XP Party')),
              DropdownMenuItem(value:'ma_rwi_giant', child:Text('Ma’rwi raksasa')),
            ], onChanged: busy ? null : (v) { if (v!=null) setState(()=>effect=v); }),
            const SizedBox(height: 12),
            if (active != null && active!['is_active']==true) Container(width:double.infinity,padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:const Color(0xFFEAF5EF),borderRadius:BorderRadius.circular(12)),child:Text('LIVE: ${active!['event_title'] ?? 'Event'}',style:const TextStyle(fontWeight:FontWeight.w900,color:Color(0xFF17634F)))),
            const SizedBox(height: 10),
            SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:busy?null:()=>_publish(true),icon:const Icon(Icons.celebration_rounded),label:Text(busy?'Menyimpan...':'AKTIFKAN EVENT'))),
            SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:busy?null:()=>_publish(false),icon:const Icon(Icons.stop_circle_outlined),label:const Text('HENTIKAN LIVE EVENT'))),
          ])),
        ] else if (isAdmin) ...[
          const SizedBox(height: 18),
          const ListTile(leading: Icon(Icons.lock_outline_rounded), title: Text('Admin Abuse Event'), subtitle: Text('Panel ini hanya dapat dibuka oleh Developer.')),
        ],
      ]),
    );
  }
}
