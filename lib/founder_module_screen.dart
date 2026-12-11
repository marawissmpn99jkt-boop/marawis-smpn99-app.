import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FounderModuleScreen extends StatefulWidget {
  const FounderModuleScreen({super.key, required this.user, required this.moduleKey, required this.title});
  final User user;
  final String moduleKey;
  final String title;
  @override
  State<FounderModuleScreen> createState() => _FounderModuleScreenState();
}

class _FounderModuleScreenState extends State<FounderModuleScreen> {
  static const gold = Color(0xFFD6AD55), bg = Color(0xFF0B1220), panel = Color(0xFF172235);
  final titleCtrl = TextEditingController(), bodyCtrl = TextEditingController();
  final rows = <Map<String,dynamic>>[];
  final stats = <String,int>{};
  final toggles = <String,bool>{'Animasi dashboard preview':true,'Efek kartu premium':true,'Diagnostik eksperimen':false,'Kontras tinggi preview':false};
  bool loading=true, saving=false;
  String? error;
  SupabaseClient get db => Supabase.instance.client;

  @override
  void initState(){super.initState();_load();}
  @override
  void dispose(){titleCtrl.dispose();bodyCtrl.dispose();super.dispose();}

  Future<List<Map<String,dynamic>>> _get(String table,String fields,{int limit=40}) async {
    final data=await db.from(table).select(fields).order('created_at',ascending:false).limit(limit);
    return List<Map<String,dynamic>>.from(data);
  }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try{
      rows.clear();stats.clear();
      final k=widget.moduleKey;
      if(k=='security'){
        rows.addAll(await _get('audit_logs','id,actor_id,action,target_table,target_id,details,created_at',limit:60));
        final bans=await db.from('account_bans').select('user_id,is_active').limit(1000);
        final appeals=await db.from('account_appeals').select('id,status').limit(1000);
        stats.addAll({
          'Blokir aktif':List<Map<String,dynamic>>.from(bans).where((x)=>x['is_active']==true).length,
          'Total banding':List<Map<String,dynamic>>.from(appeals).length,
          'Banding menunggu':List<Map<String,dynamic>>.from(appeals).where((x)=>x['status']=='pending').length,
        });
      }else if(['time_machine','developer_console'].contains(k)){
        rows.addAll(await _get('audit_logs','id,actor_id,action,target_table,target_id,details,created_at',limit:60));
      }else if(k=='broadcast'){
        rows.addAll(await _get('announcements','id,title,body,audience,is_published,created_at',limit:25));
      }else if(k=='time_capsule'){
        rows.addAll(await _get('founder_time_capsules','id,title,message,created_at',limit:50));
      }else if(['observatory','founder_world','system_recovery','version_rollback'].contains(k)){
        final p=await db.from('profiles').select('id').limit(1000);
        final m=await db.from('members').select('id').limit(1000);
        final b=await db.from('account_bans').select('user_id,is_active').limit(1000);
        final a=await db.from('account_appeals').select('id,status').limit(1000);
        final n=await db.from('announcements').select('id').limit(1000);
        stats.addAll({
          'Akun terdaftar':List<Map<String,dynamic>>.from(p).length,
          'Data anggota':List<Map<String,dynamic>>.from(m).length,
          'Blokir aktif':List<Map<String,dynamic>>.from(b).where((x)=>x['is_active']==true).length,
          'Banding masuk':List<Map<String,dynamic>>.from(a).length,
          'Pengumuman':List<Map<String,dynamic>>.from(n).length,
        });
      }
    }catch(e){error=e.toString();}
    finally{if(mounted)setState(()=>loading=false);}
  }

  void _notice(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}

  Future<void> _broadcast() async {
    final t=titleCtrl.text.trim(), b=bodyCtrl.text.trim();
    if(t.isEmpty||b.isEmpty){_notice('Judul dan isi broadcast wajib diisi.');return;}
    if(t.length>120||b.length>3000){_notice('Judul maksimal 120 karakter dan isi maksimal 3.000 karakter.');return;}
    setState(()=>saving=true);
    try{
      await db.from('announcements').insert({'title':t,'body':b,'audience':'all','is_published':true,'created_by':widget.user.id});
      titleCtrl.clear();bodyCtrl.clear();await _load();_notice('Founder Broadcast berhasil diterbitkan.');
    }catch(e){_notice('Broadcast gagal: '+e.toString());}
    finally{if(mounted)setState(()=>saving=false);}
  }

  Future<void> _saveCapsule() async {
    final t=titleCtrl.text.trim(), b=bodyCtrl.text.trim();
    if(t.isEmpty||b.isEmpty){_notice('Isi judul dan pesan Time Capsule.');return;}
    setState(()=>saving=true);
    try{
      await db.from('founder_time_capsules').insert({'title':t,'message':b,'created_by':widget.user.id});
      titleCtrl.clear();bodyCtrl.clear();await _load();_notice('Time Capsule tersimpan privat.');
    }catch(e){_notice('Gagal menyimpan: '+e.toString());}
    finally{if(mounted)setState(()=>saving=false);}
  }

  Widget _box(Widget child)=>Container(width:double.infinity,padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(17),border:Border.all(color:Colors.white12)),child:child);
  Widget _head(String t,String s)=>Padding(padding:const EdgeInsets.only(bottom:10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:17)),const SizedBox(height:4),Text(s,style:const TextStyle(color:Colors.white60,fontSize:12,height:1.4))]));
  Widget _stats()=>Wrap(spacing:9,runSpacing:9,children:stats.entries.map((e)=>SizedBox(width:(MediaQuery.of(context).size.width-53)/2,child:_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(e.value.toString(),style:const TextStyle(color:gold,fontWeight:FontWeight.w900,fontSize:25)),Text(e.key,style:const TextStyle(color:Colors.white70,fontSize:11))])))).toList());

  Widget _audit(){
    if(rows.isEmpty)return _box(const Text('Belum ada catatan aktivitas.',style:TextStyle(color:Colors.white70)));
    return Column(children:rows.map((r)=>Padding(padding:const EdgeInsets.only(bottom:8),child:_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text((r['action']??'Aktivitas').toString(),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800)),
      const SizedBox(height:4),Text((r['target_table']??'-').toString()+' • '+(r['target_id']??'-').toString(),style:const TextStyle(color:gold,fontSize:11)),
      Text('Aktor: '+(r['actor_id']??'-').toString(),style:const TextStyle(color:Colors.white60,fontSize:10)),
      if(r['details']!=null)Text(r['details'].toString(),maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white60,fontSize:10)),
      Text((r['created_at']??'').toString(),style:const TextStyle(color:Colors.white38,fontSize:9)),
    ])))).toList());
  }

  Widget _composer(bool capsule)=>_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _head(capsule?'Simpan pesan lintas generasi':'Kirim pengumuman Founder',capsule?'Arsip privat hanya dapat dibaca akun Founder.':'Pesan diterbitkan ke Pusat Pengumuman untuk seluruh anggota.'),
    TextField(controller:titleCtrl,maxLength:capsule?80:120,style:const TextStyle(color:Colors.white),decoration:const InputDecoration(labelText:'Judul',labelStyle:TextStyle(color:Colors.white70))),
    const SizedBox(height:8),
    TextField(controller:bodyCtrl,maxLength:capsule?2000:3000,minLines:3,maxLines:6,style:const TextStyle(color:Colors.white),decoration:InputDecoration(labelText:capsule?'Pesan untuk masa depan':'Isi broadcast',labelStyle:const TextStyle(color:Colors.white70))),
    const SizedBox(height:12),
    SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:saving?null:(capsule?_saveCapsule:_broadcast),icon:Icon(capsule?Icons.save_rounded:Icons.campaign_rounded),label:Text(saving?'Menyimpan...':capsule?'SIMPAN TIME CAPSULE':'TERBITKAN BROADCAST'),style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:bg))),
  ]));

  Widget _broadcastList(){
    if(rows.isEmpty)return _box(const Text('Belum ada broadcast terbaru.',style:TextStyle(color:Colors.white60)));
    return Column(children:rows.map((r)=>Padding(padding:const EdgeInsets.only(bottom:8),child:_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text((r['title']??'').toString(),style:const TextStyle(color:gold,fontWeight:FontWeight.w900)),
      const SizedBox(height:5),
      Text((r['body']??'').toString(),maxLines:4,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white70,height:1.4)),
      const SizedBox(height:7),
      Text('Audience: '+(r['audience']??'-').toString()+' • '+((r['is_published']==true)?'Published':'Draft'),style:const TextStyle(color:Colors.white38,fontSize:10)),
      Text((r['created_at']??'').toString(),style:const TextStyle(color:Colors.white38,fontSize:9)),
    ])))).toList());
  }

  Widget _capsules()=>rows.isEmpty?_box(const Text('Belum ada pesan tersimpan.',style:TextStyle(color:Colors.white60))):Column(children:rows.map((r)=>Padding(padding:const EdgeInsets.only(bottom:8),child:_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text((r['title']??'').toString(),style:const TextStyle(color:gold,fontWeight:FontWeight.w900,fontSize:15)),const SizedBox(height:7),Text((r['message']??'').toString(),style:const TextStyle(color:Colors.white,height:1.5)),const SizedBox(height:8),Text((r['created_at']??'').toString(),style:const TextStyle(color:Colors.white38,fontSize:10))])))).toList());

  Widget _inventory(){
    const items=[
      ['Founder Crown','Identitas utama pemilik sistem',Icons.workspace_premium_rounded],
      ['Founder Nameplate','Label Founder permanen',Icons.badge_rounded],
      ['Founder Profile Frame','Bingkai profil eksklusif',Icons.crop_square_rounded],
      ['Founder Passport','Arsip perjalanan kepemimpinan',Icons.menu_book_rounded],
      ['Founder Soundtrack','Slot tema audio (belum otomatis diputar)',Icons.music_note_rounded],
      ['Developer Achievements','Koleksi pencapaian pengembangan',Icons.emoji_events_rounded],
    ];
    return Column(children:items.map((x)=>Padding(padding:const EdgeInsets.only(bottom:8),child:_box(Row(children:[Icon(x[2] as IconData,color:gold,size:27),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(x[0] as String,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800)),Text(x[1] as String,style:const TextStyle(color:Colors.white60,fontSize:11))])),const Icon(Icons.verified_rounded,color:gold)])))).toList());
  }

  Widget _lab()=>Column(children:[
    _box(Column(children:[_head('Sandbox eksperimen','Saklar hanya memengaruhi preview layar ini, bukan aplikasi anggota.'),...toggles.entries.map((e)=>SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(e.key,style:const TextStyle(color:Colors.white,fontSize:13)),value:e.value,activeColor:gold,onChanged:(v)=>setState(()=>toggles[e.key]=v)))])),
    const SizedBox(height:12),
    AnimatedContainer(duration:const Duration(milliseconds:300),padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:toggles['Kontras tinggi preview']==true?Colors.black:const Color(0xFF293A54),borderRadius:BorderRadius.circular(18),border:Border.all(color:toggles['Efek kartu premium']==true?gold:Colors.white24),boxShadow:toggles['Efek kartu premium']==true?[const BoxShadow(color:Color(0x44D6AD55),blurRadius:18)]:[]),child:Row(children:[Icon(Icons.auto_awesome_rounded,color:gold,size:toggles['Animasi dashboard preview']==true?34:25),const SizedBox(width:12),const Text('Founder Lab Preview',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900))])),
  ]);

  Widget _recovery()=>_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _head('System Recovery','Pemeriksaan koneksi dan kesiapan pemulihan.'),
    const Row(children:[Icon(Icons.check_circle_rounded,color:Color(0xFF56C596)),SizedBox(width:9),Expanded(child:Text('Database berhasil dibaca saat panel dimuat.',style:TextStyle(color:Colors.white)))]),
    const SizedBox(height:12),
    const Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.lock_clock_rounded,color:gold),SizedBox(width:9),Expanded(child:Text('Restore belum tersedia karena belum ada integrasi backup/restore terverifikasi. Tombol pemulihan destruktif tidak disediakan.',style:TextStyle(color:Colors.white70,height:1.4)))]),
    const SizedBox(height:12),OutlinedButton.icon(onPressed:loading?null:_load,icon:const Icon(Icons.health_and_safety_rounded),label:const Text('UJI KONEKSI ULANG')),
  ]));

  Widget _console()=>_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    _head('Developer Console','Diagnostik read-only; tidak menampilkan secret key.'),
    SelectableText('Founder UID: '+widget.user.id,style:const TextStyle(color:gold,fontSize:11)),
    SelectableText('Email: '+(widget.user.email??'-'),style:const TextStyle(color:Colors.white70,fontSize:11)),
    Text('Audit log: '+rows.length.toString()+' catatan terbaru',style:const TextStyle(color:Colors.white70)),
    const SizedBox(height:8),const Text('Query arbitrer dan pengubahan database langsung tidak dibuka dari aplikasi klien.',style:TextStyle(color:Colors.white60,fontSize:11,height:1.4)),
  ]));

  Widget _content(){
    switch(widget.moduleKey){
      case 'security': return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_box(_head('Security Command','Ringkasan keamanan dan riwayat aktivitas administratif.')),_stats(),_audit()]);
      case 'time_machine': return Column(children:[_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_head('Time Machine','Jelajahi riwayat perubahan yang tercatat.'),const Text('Audit log bukan backup database sehingga tidak menyediakan restore otomatis.',style:TextStyle(color:Colors.white70,height:1.4))])),_audit()]);
      case 'feature_lab': return _lab();
      case 'observatory': return Column(children:[_box(_head('System Observatory','Ringkasan data inti database Marawis.')),_stats()]);
      case 'broadcast': return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_composer(false),const SizedBox(height:18),_head('Broadcast terbaru',''),_broadcastList()]);
      case 'inventory': return Column(children:[_box(_head('Developer Inventory','Koleksi identitas dan item Founder.')),_inventory()]);
      case 'secret_room': return Column(children:[_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_head('Founder Vault','Ruang privat untuk akses dan informasi pengembang.'),const Text('Akses modul dibatasi identitas akun Founder tetap, bukan label role yang dapat diedit.',style:TextStyle(color:Colors.white70,height:1.5)),const SizedBox(height:12),const Text('EXPERIMENTAL ACCESS',style:TextStyle(color:gold,fontWeight:FontWeight.w900,letterSpacing:1.2,fontSize:10))])),_box(const Text('• Feature Laboratory\n• System Observatory\n• Developer Console\n• Founder Time Capsule',style:TextStyle(color:Colors.white70,height:1.8)))]);
      case 'founder_world': return Column(children:[_box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_head('Founder World','Ruang identitas dan perjalanan Founder.'),const Text('BUILD • LEAD • INSPIRE',style:TextStyle(color:gold,fontWeight:FontWeight.w900,letterSpacing:1.3))])),_stats()]);
      case 'time_capsule': return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_composer(true),const SizedBox(height:18),_head('Arsip Founder',''),_capsules()]);
      case 'version_rollback': return _box(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_head('Version & Rollback','Pantau riwayat dan jalur pemulihan rilis.'),const Text('Rollback otomatis belum diaktifkan. Pemulihan versi dilakukan melalui workflow GitHub yang ditinjau agar tidak menimpa perubahan terbaru.',style:TextStyle(color:Colors.white70,height:1.5)),const SizedBox(height:12),const SelectableText('Repository: marawissmpn99jkt-boop/marawis-smpn99-app.',style:TextStyle(color:gold,fontSize:11)),const SizedBox(height:8),const Text('Data anggota tidak dihapus atau di-rollback oleh modul ini.',style:TextStyle(color:Colors.white60,fontSize:11))]));
      case 'system_recovery': return _recovery();
      case 'developer_console': return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[_console(),const SizedBox(height:12),_head('Audit log terbaru',''),_audit()]);
      default: return _box(const Text('Modul tidak dikenal.',style:TextStyle(color:Colors.white)));
    }
  }

  @override
  Widget build(BuildContext context)=>Scaffold(
    backgroundColor:bg,
    appBar:AppBar(backgroundColor:bg,foregroundColor:Colors.white,title:Text(widget.title),actions:[IconButton(onPressed:loading?null:_load,icon:const Icon(Icons.refresh_rounded))]),
    body:loading?const Center(child:CircularProgressIndicator(color:gold)):ListView(padding:const EdgeInsets.fromLTRB(16,12,16,32),children:[
      if(error!=null)_box(Text('Data belum dapat dimuat: '+error!,style:const TextStyle(color:Color(0xFFFF9B9B)))),
      if(error!=null)const SizedBox(height:10),
      _content(),
    ]),
  );
}
