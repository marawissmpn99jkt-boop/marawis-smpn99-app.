import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CertificateWelcomeGate extends StatefulWidget {
  const CertificateWelcomeGate({super.key,required this.userId,required this.homeBuilder});
  final String userId;
  final Widget Function() homeBuilder;
  @override State<CertificateWelcomeGate> createState()=>_CertificateWelcomeGateState();
}
class _CertificateWelcomeGateState extends State<CertificateWelcomeGate>{
  Map<String,dynamic>? cert; bool loading=true,busy=false; String? error;
  @override void initState(){super.initState();_load();}
  Future<void> _load() async{
    try{final r=await Supabase.instance.client.from('marawis_certificates').select().eq('recipient_id',widget.userId).eq('is_published',true).isFilter('welcome_seen_at',null).isFilter('revoked_at',null).order('issued_at').limit(1).maybeSingle();if(mounted)setState(()=>cert=r);}
    catch(e){if(mounted)setState(()=>error=e.toString());}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> _continue() async{
    if(cert==null||busy)return;setState(()=>busy=true);
    try{await Supabase.instance.client.from('marawis_certificates').update({'welcome_seen_at':DateTime.now().toUtc().toIso8601String()}).eq('id',cert!['id']).eq('recipient_id',widget.userId);if(!mounted)return;setState(()=>loading=true);await _load();}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Gagal melanjutkan: '+e.toString())));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    if(loading)return const Scaffold(body:Center(child:CircularProgressIndicator()));
    if(error!=null)return Scaffold(body:Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[Text('Sertifikat belum dapat dimuat: '+error!),FilledButton(onPressed:(){setState(()=>loading=true);_load();},child:const Text('Coba lagi'))]))));
    if(cert==null)return widget.homeBuilder();
    return Scaffold(backgroundColor:const Color(0xFFF3F8F5),body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:680),child:ListView(padding:const EdgeInsets.all(20),shrinkWrap:true,children:[
      const SizedBox(height:20),const Icon(Icons.celebration_rounded,color:Color(0xFFC99B3D),size:48),
      const SizedBox(height:12),const Text('SELAMAT!',textAlign:TextAlign.center,style:TextStyle(color:Color(0xFF167D68),fontSize:30,fontWeight:FontWeight.w900)),
      const Text('Ada pencapaian baru yang ingin kami rayakan.',textAlign:TextAlign.center),
      const SizedBox(height:24),_CertificatePreview(certificate:cert!),
      const SizedBox(height:20),SizedBox(height:52,child:FilledButton.icon(onPressed:busy?null:()=>_printCertificate(cert!),icon:const Icon(Icons.download_rounded),label:const Text('Unduh Sertifikat PDF'))),
      const SizedBox(height:10),SizedBox(height:52,child:OutlinedButton.icon(onPressed:busy?null:_continue,icon:const Icon(Icons.arrow_forward_rounded),label:const Text('Lanjut ke Dashboard'))),
      const SizedBox(height:12),const Text('Pencapaian ini juga dibagikan di Pusat Pengumuman agar seluruh keluarga Marawis dapat ikut memberikan apresiasi.',textAlign:TextAlign.center,style:TextStyle(color:Color(0xFF829087),fontSize:11,height:1.5))
    ])))));
  }
}

class CertificateCenterScreen extends StatefulWidget{
  const CertificateCenterScreen({super.key,required this.role,required this.userId});
  final String role,userId;
  @override State<CertificateCenterScreen> createState()=>_CertificateCenterScreenState();
}
class _CertificateCenterScreenState extends State<CertificateCenterScreen>{
  final db=Supabase.instance.client; final search=TextEditingController(); late Future<List<Map<String,dynamic>>> future;
  bool issuing=false;
  bool get admin=>widget.role=='pengurus'||widget.role=='pembina';
  @override void initState(){super.initState();future=_load();}
  @override void dispose(){search.dispose();super.dispose();}
  Future<List<Map<String,dynamic>>> _load()async{final r=await db.from('marawis_certificates').select().eq('is_published',true).isFilter('revoked_at',null).order('issued_at',ascending:false).limit(200).timeout(const Duration(seconds:15));return List<Map<String,dynamic>>.from(r);}
  void _refresh()=>setState(()=>future=_load());
  void _msg(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
  Future<void> _issue()async{
    if(issuing)return;
    setState(()=>issuing=true);
    try{
      // Open the dialog immediately. Loading the member list must never leave
      // the FAB spinning without telling the user what is happening.
      final result=await Navigator.of(context).push<Map<String,String>>(
        MaterialPageRoute(builder:(_)=>const _IssueCertificatePage()),
      );
      if(result==null||!mounted)return;
      final user=db.auth.currentUser;
      if(user==null)throw Exception('Sesi login tidak ditemukan. Silakan login ulang.');
      final now=DateTime.now().toUtc();
      final number='MRW-'+now.year.toString()+now.month.toString().padLeft(2,'0')+now.day.toString().padLeft(2,'0')+'-'+now.microsecondsSinceEpoch.toString().substring(8);
      final recipient=result['recipient_name']!;
      final row=await db.from('marawis_certificates').insert({
        'certificate_number':number,
        'recipient_id':result['recipient_id'],
        'recipient_name':recipient,
        'certificate_title':result['title'],
        'description':result['description']??'',
        'issuer_name':'Alfryza Vito Yuliansa',
        'issuer_title':'Developer & Ketua Marawis IT Company Periode 2025/2026',
        'issued_by':user.id,
        'issued_at':now.toIso8601String(),
        'is_published':true,
      }).select().single();
      final announcement=await db.from('announcements').insert({
        'title':'🎉 Pencapaian: '+recipient,
        'body':'Selamat kepada '+recipient+' atas pencapaian "'+result['title']!+'". '+((result['description']??'').isEmpty?'Sertifikat penghargaan resmi telah diterbitkan oleh Pusat Marawis.':result['description']!)+' Nomor sertifikat: '+number+'.',
        'audience':'all',
        'is_published':true,
        'created_by':user.id,
      }).select('id').single();
      await db.from('marawis_certificates').update({'announcement_id':announcement['id']}).eq('id',row['id']);
      if(!mounted)return;
      _refresh();
      _msg('Sertifikat berhasil diterbitkan untuk '+recipient+'.');
    }catch(e){
      if(mounted)_msg('Penerbitan gagal: '+e.toString());
    }finally{
      if(mounted)setState(()=>issuing=false);
    }
  }
  Future<void> _verify(String n)async{
    if(n.trim().isEmpty)return;
    try{final r=await db.from('marawis_certificates').select().eq('certificate_number',n.trim()).maybeSingle();if(!mounted)return;showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:Text(r==null?'Sertifikat tidak ditemukan':r['revoked_at']==null?'Sertifikat terdaftar':'Sertifikat dicabut'),content:Text(r==null?'Nomor tidak ditemukan.':r['recipient_name'].toString()+'\n'+r['certificate_title'].toString()+'\n'+n+'\nStatus: '+(r['revoked_at']==null?'Berlaku':'Tidak berlaku')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Tutup'))]));}catch(e){_msg('Verifikasi gagal: '+e.toString());}
  }
  @override Widget build(BuildContext context){
    final q=search.text.toLowerCase().trim();
    return Scaffold(appBar:AppBar(automaticallyImplyLeading:false,leading:Navigator.of(context).canPop()?IconButton(onPressed:()=>Navigator.of(context).maybePop(),icon:const Icon(Icons.arrow_back_rounded)):null,title:const Text('Certificate Center'),actions:[IconButton(onPressed:_refresh,icon:const Icon(Icons.refresh))]),
      floatingActionButton:admin?FloatingActionButton.extended(onPressed:issuing?null:_issue,icon:issuing?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.add),label:Text(issuing?'Memuat...':'Terbitkan')):null,
      body:FutureBuilder<List<Map<String,dynamic>>>(future:future,builder:(ctx,s){
        if(s.connectionState!=ConnectionState.done)return const Center(child:Column(mainAxisSize:MainAxisSize.min,children:[CircularProgressIndicator(),SizedBox(height:12),Text('Memuat arsip sertifikat...')]));
        if(s.hasError)return Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.cloud_off_rounded,size:42),const SizedBox(height:10),const Text('Arsip sertifikat tidak dapat dimuat.'),Text(s.error.toString(),textAlign:TextAlign.center,style:const TextStyle(fontSize:11)),const SizedBox(height:12),FilledButton.icon(onPressed:_refresh,icon:const Icon(Icons.refresh),label:const Text('Coba lagi'))])));
        final items=(s.data??[]).where((c)=>(c['recipient_name'].toString()+' '+c['certificate_title'].toString()+' '+c['certificate_number'].toString()).toLowerCase().contains(q)).toList();
        return SafeArea(child:SingleChildScrollView(physics:const ClampingScrollPhysics(),padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF145B49),Color(0xFF21866D)]),borderRadius:BorderRadius.circular(22)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.workspace_premium,color:Color(0xFFFFD982),size:34),SizedBox(height:10),Text('Apresiasi untuk setiap kontribusi.',style:TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w900)),Text('Arsip sertifikat dan pencapaian keluarga Marawis.',style:TextStyle(color:Colors.white70,fontSize:12))])),
          const SizedBox(height:15),
          CupertinoTextField(controller:search,onChanged:(_)=>setState((){}),placeholder:'Cari nama / pencapaian / nomor',padding:const EdgeInsets.symmetric(horizontal:14,vertical:15),prefix:const Padding(padding:EdgeInsets.only(left:12),child:Icon(CupertinoIcons.search,color:Color(0xFF52665B))),suffix:CupertinoButton(padding:const EdgeInsets.symmetric(horizontal:10),onPressed:()=>_verify(search.text),child:const Icon(CupertinoIcons.checkmark_seal,color:Color(0xFF167D68))),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFFD8E3DD)))),
          const SizedBox(height:16),Text('Sertifikat diterbitkan · '+items.length.toString(),style:const TextStyle(fontWeight:FontWeight.w900,fontSize:17)),
          if(items.isEmpty)Container(margin:const EdgeInsets.only(top:14),padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0xFFE2EBE5))),child:const Column(children:[Icon(Icons.workspace_premium_outlined,size:38,color:Color(0xFF8AA397)),SizedBox(height:10),Text('Belum ada sertifikat yang cocok.',textAlign:TextAlign.center)])),
          ...items.map((c)=>Card(color:Colors.white,child:ListTile(leading:const CircleAvatar(backgroundColor:Color(0xFFFFF4D8),child:Icon(Icons.workspace_premium,color:Color(0xFFB78A32))),title:Text(c['certificate_title'].toString(),style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text(c['recipient_name'].toString()+'\n'+c['certificate_number'].toString()),isThreeLine:true,trailing:IconButton(onPressed:()=>_printCertificate(c),icon:const Icon(Icons.download_rounded)),onTap:()=>showDialog<void>(context:context,builder:(_)=>Dialog(child:Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[_CertificatePreview(certificate:c),QrImageView(data:'MARAWIS-CERT:'+c['certificate_number'].toString(),size:110),const Text('Masukkan nomor pada Certificate Center untuk memeriksa status.',textAlign:TextAlign.center,style:TextStyle(fontSize:10))])))))))
        ])));
      }));
  }
}

class _IssueCertificatePage extends StatefulWidget{
  const _IssueCertificatePage();
  @override State<_IssueCertificatePage> createState()=>_IssueCertificatePageState();
}
class _IssueCertificatePageState extends State<_IssueCertificatePage>{
  final db=Supabase.instance.client;
  final title=TextEditingController(),description=TextEditingController(),memberSearch=TextEditingController();
  List<Map<String,dynamic>> people=[];
  String? person,error;
  bool loading=true,showPicker=false;
  List<Map<String,dynamic>> get filteredPeople {
    final q=memberSearch.text.trim().toLowerCase();
    final rows=people.where((p)=>(p['display_name']??'').toString().toLowerCase().contains(q)).toList();
    rows.sort((a,b){
      final an=(a['display_name']??'').toString().toLowerCase();
      final bn=(b['display_name']??'').toString().toLowerCase();
      final ap=q.isNotEmpty&&an.startsWith(q),bp=q.isNotEmpty&&bn.startsWith(q);
      if(ap!=bp)return ap?-1:1;
      return an.compareTo(bn);
    });
    return rows;
  }
  @override void initState(){super.initState();title.addListener(_refreshForm);memberSearch.addListener(_refreshForm);_loadPeople();}
  void _refreshForm(){if(mounted)setState((){});}
  @override void dispose(){title.removeListener(_refreshForm);memberSearch.removeListener(_refreshForm);title.dispose();description.dispose();memberSearch.dispose();super.dispose();}
  Future<void> _loadPeople()async{
    if(mounted)setState(()=>loading=true);
    error=null;
    try{
      // Read selectable recipients from the app's member directory.
      // This is the same source used by the member directory screen.
      final rows=await db.from('members')
          .select('id,display_name,membership_status')
          .order('display_name')
          .limit(500)
          .timeout(const Duration(seconds:15));
      if(!mounted)return;
      people=List<Map<String,dynamic>>.from(rows);
      people=people.where((p)=>(p['display_name']??'').toString().trim().isNotEmpty).toList();
      if(people.isEmpty)error='Belum ada anggota yang tersedia di direktori Marawis.';
    }catch(e){if(mounted)error='Gagal mengambil daftar anggota: $e';}
    if(mounted)setState(()=>loading=false);
  }
  void _togglePicker() {
    if(loading||people.isEmpty)return;
    FocusScope.of(context).unfocus();
    setState(()=>showPicker=!showPicker);
  }
  void _selectPerson(Map<String,dynamic> member) {
    setState(() {
      person=member['id'].toString();
      showPicker=false;
      memberSearch.clear();
    });
  }
  void _submit(){
    if(person==null||title.text.trim().isEmpty)return;
    final selected=people.firstWhere((p)=>p['id'].toString()==person);
    Navigator.of(context).pop(<String,String>{
      'recipient_id':person!,
      'recipient_name':(selected['display_name']??'Anggota Marawis').toString(),
      'title':title.text.trim(),
      'description':description.text.trim(),
    });
  }
  InputDecoration _decoration(String label,String hint)=>InputDecoration(
    labelText:label,hintText:hint,filled:true,fillColor:Colors.white,
    isDense:true,contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:16),
    border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFFD8E3DD))),
    enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFFD8E3DD))),
    focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFF167D68),width:1.6)),
  );
  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:const Color(0xFFF6F9F7),
    appBar:AppBar(automaticallyImplyLeading:false,leading:IconButton(onPressed:()=>Navigator.of(context).maybePop(),icon:const Icon(Icons.arrow_back_rounded)),title:const Text('Terbitkan Sertifikat'),backgroundColor:const Color(0xFFF6F9F7),surfaceTintColor:Colors.transparent),
    body:SafeArea(child:SingleChildScrollView(
      padding:const EdgeInsets.fromLTRB(20,18,20,32),
      child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:620),child:Column(
        crossAxisAlignment:CrossAxisAlignment.stretch,
        children:[
          Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFFE2EBE5))),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('Data penerbitan',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900,color:Color(0xFF193B30))),
            SizedBox(height:6),Text('Pilih penerima dan isi informasi penghargaan sebelum menerbitkan.',style:TextStyle(height:1.45,color:Color(0xFF52665B))),
          ])),
          const SizedBox(height:16),
          if(loading)Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:const Row(children:[SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2)),SizedBox(width:12),Expanded(child:Text('Mengambil daftar anggota...'))])),
          if(!loading&&error!=null)Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),child:Column(children:[const Icon(Icons.cloud_off_rounded,size:36,color:Color(0xFFB7791F)),const SizedBox(height:8),Text(error!,textAlign:TextAlign.center),const SizedBox(height:10),OutlinedButton.icon(onPressed:_loadPeople,icon:const Icon(Icons.refresh),label:const Text('Coba lagi'))])),
          const Text('Pilih penerima sertifikat',style:TextStyle(fontWeight:FontWeight.w700,color:Color(0xFF193B30))),
          const SizedBox(height:7),
          if(loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(children: [
                SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)),
                SizedBox(width:10),
                Text('Mengambil daftar anggota...')
              ]),
            )
          else if(error==null) ...[
            OutlinedButton.icon(
              onPressed: _togglePicker,
              icon: Icon(showPicker?Icons.close_rounded:Icons.person_search_rounded),
              label: Text(person == null ? (showPicker?'Tutup daftar anggota':'Cari dan pilih anggota') : 'Ganti anggota'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                alignment: Alignment.centerLeft,
                foregroundColor: const Color(0xFF145B49),
                side: const BorderSide(color: Color(0xFFD8E3DD)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            if(showPicker) ...[
              const SizedBox(height:10),
              Container(
                padding:const EdgeInsets.all(12),
                decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0xFFD8E3DD))),
                child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                  TextField(
                    controller:memberSearch,
                    autofocus:true,
                    decoration:InputDecoration(
                      hintText:'Ketik nama anggota, contoh: R',
                      prefixIcon:const Icon(Icons.search_rounded),
                      suffixIcon:memberSearch.text.isEmpty?null:IconButton(onPressed:memberSearch.clear,icon:const Icon(Icons.close_rounded)),
                      border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)),
                      isDense:true,
                    ),
                  ),
                  const SizedBox(height:8),
                  Text('${filteredPeople.length} nama ditemukan',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:Color(0xFF52665B))),
                  const SizedBox(height:6),
                  SizedBox(
                    height:260,
                    child:filteredPeople.isEmpty
                      ? const Center(child:Text('Nama tidak ditemukan. Coba kata kunci lain.',textAlign:TextAlign.center))
                      :ListView.separated(
                        itemCount:filteredPeople.length,
                        separatorBuilder:(_,__)=>const Divider(height:1),
                        itemBuilder:(context,index){
                          final member=filteredPeople[index];
                          return ListTile(
                            dense:true,
                            contentPadding:const EdgeInsets.symmetric(horizontal:4),
                            leading:const CircleAvatar(radius:17,backgroundColor:Color(0xFFE8F5EF),child:Icon(Icons.person_outline,color:Color(0xFF145B49),size:18)),
                            title:Text((member['display_name']??'Anggota').toString(),style:const TextStyle(fontWeight:FontWeight.w700)),
                            trailing:const Icon(Icons.add_circle_outline_rounded,color:Color(0xFF167D68)),
                            onTap:()=>_selectPerson(member),
                          );
                        },
                      ),
                  ),
                ]),
              ),
            ],
            if(person!=null) ...[
              const SizedBox(height:8),
              Builder(builder:(context){
                final chosen=people.firstWhere((p)=>p['id'].toString()==person,orElse:()=>{});
                return Container(
                  padding:const EdgeInsets.symmetric(horizontal:12,vertical:12),
                  decoration:BoxDecoration(color:const Color(0xFFE8F5EF),borderRadius:BorderRadius.circular(12),border:Border.all(color:const Color(0xFFB9DCCB))),
                  child:Row(children:[
                    const Icon(Icons.check_circle,color:Color(0xFF167D68),size:20),
                    const SizedBox(width:8),
                    Expanded(child:Text((chosen['display_name']??'Anggota').toString(),style:const TextStyle(color:Color(0xFF145B49),fontWeight:FontWeight.w800))),
                    TextButton(onPressed:()=>setState(()=>person=null),child:const Text('Hapus')),
                  ]),
                );
              }),
            ],
            Padding(
              padding:const EdgeInsets.only(top:6),
              child:Text(people.length.toString()+' profil tersedia · ketuk tombol untuk mencari',style:const TextStyle(fontSize:11,color:Color(0xFF829087))),
            ),
          ],
          const SizedBox(height:14),
          const Text('Judul pencapaian',style:TextStyle(fontWeight:FontWeight.w700,color:Color(0xFF193B30))),
          const SizedBox(height:7),
          CupertinoTextField(controller:title,maxLength:100,placeholder:'Contoh: Anggota Teraktif',padding:const EdgeInsets.symmetric(horizontal:16,vertical:16),style:const TextStyle(color:Color(0xFF193B30),fontSize:16),placeholderStyle:const TextStyle(color:Color(0xFF8A9991)),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFFD8E3DD)))),
          const SizedBox(height:16),
          const Text('Keterangan',style:TextStyle(fontWeight:FontWeight.w700,color:Color(0xFF193B30))),
          const SizedBox(height:7),
          CupertinoTextField(controller:description,maxLength:500,minLines:3,maxLines:5,placeholder:'Tuliskan alasan atau deskripsi penghargaan',padding:const EdgeInsets.symmetric(horizontal:16,vertical:14),style:const TextStyle(color:Color(0xFF193B30),fontSize:16),placeholderStyle:const TextStyle(color:Color(0xFF8A9991)),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFFD8E3DD)))),
          const SizedBox(height:20),
          SizedBox(height:54,child:FilledButton.icon(
            onPressed:loading||error!=null||person==null||title.text.trim().isEmpty?null:_submit,
            icon:const Icon(Icons.workspace_premium),label:const Text('Terbitkan Sertifikat'),
            style:FilledButton.styleFrom(backgroundColor:const Color(0xFF167D68),foregroundColor:Colors.white),
          )),
        ],
      ))),
    )),
  );
}

class _MemberPickerPage extends StatefulWidget {
  const _MemberPickerPage({required this.people});
  final List<Map<String,dynamic>> people;

  @override
  State<_MemberPickerPage> createState() => _MemberPickerPageState();
}

class _MemberPickerPageState extends State<_MemberPickerPage> {
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final matches = widget.people.where((member) {
      final name = (member['display_name'] ?? '').toString().trim().toLowerCase();
      return name.contains(q);
    }).toList()
      ..sort((a, b) {
        final an = (a['display_name'] ?? '').toString().toLowerCase();
        final bn = (b['display_name'] ?? '').toString().toLowerCase();
        final aStarts = q.isNotEmpty && an.startsWith(q);
        final bStarts = q.isNotEmpty && bn.startsWith(q);
        if (aStarts != bStarts) return aStarts ? -1 : 1;
        return an.compareTo(bn);
      });

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Pilih anggota'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: ListView.builder(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          itemCount: matches.isEmpty ? 3 : matches.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFD8E3DD)),
                ),
                child: TextField(
                  controller: search,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Cari nama anggota, contoh: R',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: search.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              search.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close),
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              );
            }

            if (index == 1) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${matches.length} nama ditemukan',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF52665B),
                  ),
                ),
              );
            }

            if (matches.isEmpty) {
              return Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Nama tidak ditemukan. Coba kata kunci lain.',
                  textAlign: TextAlign.center,
                ),
              );
            }

            final member = matches[index - 2];
            final name = (member['display_name'] ?? 'Anggota').toString();
            final status = (member['membership_status'] ?? 'aktif').toString();

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 7),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8F5EF),
                  child: Icon(Icons.person_outline, color: Color(0xFF145B49)),
                ),
                title: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: status == 'aktif' ? null : Text('Status: $status'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).pop(member),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CertificatePreview extends StatelessWidget{
  const _CertificatePreview({required this.certificate});final Map<String,dynamic> certificate;
  @override Widget build(BuildContext context)=>Container(width:double.infinity,padding:const EdgeInsets.all(18),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF155B49),Color(0xFF0D3F34)]),borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xFFD9B45C),width:2)),child:Column(children:[
    const Text('MARAWIS SMPN 99 JAKARTA',style:TextStyle(color:Color(0xFFFFE6A6),fontSize:9,fontWeight:FontWeight.w900,letterSpacing:1.4)),const SizedBox(height:12),const Icon(Icons.workspace_premium,color:Color(0xFFFFD982),size:36),const Text('SERTIFIKAT PENGHARGAAN',textAlign:TextAlign.center,style:TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900)),const SizedBox(height:10),const Text('Diberikan kepada',style:TextStyle(color:Color(0xFFD8E9E1),fontSize:10)),Text(certificate['recipient_name'].toString(),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xFFFFE6A6),fontSize:20,fontWeight:FontWeight.w900)),const SizedBox(height:7),Text(certificate['certificate_title'].toString(),textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:13,fontWeight:FontWeight.w800)),if((certificate['description']??'').toString().isNotEmpty)Text(certificate['description'].toString(),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xFFD8E9E1),fontSize:10)),const SizedBox(height:12),Text('Nomor: '+certificate['certificate_number'].toString(),style:const TextStyle(color:Color(0xFFE5D4A5),fontSize:9)),Text(certificate['issuer_name'].toString(),style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w800)),Text(certificate['issuer_title'].toString(),textAlign:TextAlign.center,style:const TextStyle(color:Color(0xFFD8E9E1),fontSize:8))
  ]));
}
Future<void> _printCertificate(Map<String,dynamic> c)async{
  final d=DateTime.tryParse(c['issued_at'].toString())?.toLocal();
  final date=d==null?'':d.day.toString()+'/'+d.month.toString()+'/'+d.year.toString();
  final document=pw.Document();document.addPage(pw.Page(pageFormat:const pdf.PdfPageFormat(842,595),margin:const pw.EdgeInsets.all(28),build:(_)=>pw.Container(decoration:pw.BoxDecoration(border:pw.Border.all(color:const pdf.PdfColor(.78,.62,.28),width:4)),padding:const pw.EdgeInsets.all(28),child:pw.Column(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,children:[
    pw.Text('MARAWIS SMPN 99 JAKARTA',style:pw.TextStyle(fontSize:15,fontWeight:pw.FontWeight.bold,color:const pdf.PdfColor(.08,.36,.28),letterSpacing:2)),pw.Text('SERTIFIKAT PENGHARGAAN',style:pw.TextStyle(fontSize:27,fontWeight:pw.FontWeight.bold)),pw.Text('Diberikan dengan bangga kepada',style:const pw.TextStyle(fontSize:13)),pw.Text(c['recipient_name'].toString(),style:pw.TextStyle(fontSize:30,fontWeight:pw.FontWeight.bold,color:const pdf.PdfColor(.08,.36,.28))),pw.Text(c['certificate_title'].toString(),style:pw.TextStyle(fontSize:18,fontWeight:pw.FontWeight.bold)),pw.Text(c['description'].toString(),style:const pw.TextStyle(fontSize:12)),
    pw.Row(mainAxisAlignment:pw.MainAxisAlignment.spaceBetween,crossAxisAlignment:pw.CrossAxisAlignment.end,children:[pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.start,children:[pw.Text('Nomor: '+c['certificate_number'].toString(),style:const pw.TextStyle(fontSize:9)),pw.Text('Tanggal: '+date,style:const pw.TextStyle(fontSize:9)),pw.SizedBox(height:7),pw.BarcodeWidget(barcode:pw.Barcode.qrCode(),data:'MARAWIS-CERT:'+c['certificate_number'].toString(),width:58,height:58)]),pw.Column(children:[pw.Text(c['issuer_name'].toString(),style:pw.TextStyle(fontSize:11,fontWeight:pw.FontWeight.bold)),pw.Text(c['issuer_title'].toString(),style:const pw.TextStyle(fontSize:8))])])
  ]))));await Printing.layoutPdf(onLayout:(_)=>document.save(),name:'Sertifikat-'+c['certificate_number'].toString()+'.pdf');
}
