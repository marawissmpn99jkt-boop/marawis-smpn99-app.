import 'package:material_ui/material_ui.dart';

class DivisionsScreen extends StatelessWidget {
  const DivisionsScreen({super.key});

  static const data = <_Division>[
    _Division('Dewan Pertimbangan Marawis','DPM','Menilai kualitas, kelayakan, dan manfaat usulan.',Color(0xFF078A68),Icons.account_balance_rounded,'Diaz Reval D.','Bayu','Umam',['Satria'],[
      'Menilai apakah suatu usulan layak diterapkan.',
      'Mempertimbangkan dampak jangka pendek dan jangka panjang.',
      'Menilai manfaat usulan bagi Marawis.',
      'Mempertimbangkan efektivitas, kebutuhan, dan kemungkinan pelaksanaan.',
      'Memberikan rekomendasi: Layak, Layak dengan revisi, atau Tidak layak.',
    ]),
    _Division('Komisi Penegakan Marawis','KPM','Mengawal kepatuhan terhadap aturan dan ketetapan internal Marawis.',Color(0xFF1761B7),Icons.gavel_rounded,'Achmad Faeyza Purwo Tjoendoko','Fathir','Rendyka Arie Prasetio',['Moreno'],[
      'Menguasai dan memahami Kebijakan Internal Marawis serta SKHMM.',
      'Memeriksa apakah suatu usulan bertentangan dengan ketetapan yang lebih tinggi.',
      'Menentukan apakah usulan dapat diterapkan dari sisi aturan.',
      'Mengawasi pelaksanaan kebijakan yang telah disahkan.',
      'Memberikan status: Sesuai, Perlu Penyesuaian, atau Bertentangan.',
    ]),
    _Division('Direktorat Perkembangan, Program, Kedisiplinan, Evaluasi, Humas & Media Marawis','DPPKEHMM','Menjalankan kegiatan operasional sekaligus mengembangkan kualitas organisasi dan anggotanya.',Color(0xFF172A49),Icons.corporate_fare_rounded,'Keyro Zahran Ugo','Achmad Faeyza Purwo Tjoendoko','Diaz Reval D.',['Riffat','Umam'],[
      'Perkembangan: meningkatkan kemampuan, kekompakan, kreativitas, dan regenerasi anggota.',
      'Program: merancang, mengoordinasikan, memantau, dan mengevaluasi program kerja.',
      'Kedisiplinan: memantau kehadiran, ketepatan waktu, dan kepatuhan; mencatat pelanggaran tanpa mengambil alih kewenangan KPM.',
      'Evaluasi: mengumpulkan data kehadiran, keaktifan, kemampuan, dan partisipasi serta menyusun laporan berkala.',
      'Humas: menjalin komunikasi dengan pembina, pelatih, organisasi lain, dan pihak sekolah.',
      'Media: mengelola dokumentasi, publikasi, media sosial, media informasi, dan media digital Marawis.',
      'Melaksanakan keputusan Ketua, mengoordinasikan operasional, menyampaikan laporan dan rekomendasi, serta berkoordinasi dengan DPM, KPM, pembina, dan pelatih.',
      'Tidak menetapkan atau mengubah kebijakan yang menjadi kewenangan Ketua, DPM, atau KPM.',
    ], 'assets/images/dppkehm.webp'),
    _Division('Marawis IT Company','MARAWIS IT','Mengembangkan, mengelola, dan menjaga ekosistem teknologi digital Marawis.',Color(0xFF1761B7),Icons.memory_rounded,'Keyro Zahran Ugo','Achmad Faeyza Purwo Tjoendoko','Rendyka Arie P.',['Dias','Fatir','Bayu'],[
      'Pengembangan sistem: membangun dan mengembangkan website, aplikasi, serta fitur digital Marawis.',
      'Pemeliharaan teknologi: memantau layanan digital, memperbaiki bug, dan memastikan fitur berjalan baik.',
      'Infrastruktur digital: mengelola database, autentikasi, hosting, integrasi layanan, dan kebutuhan teknis aplikasi.',
      'Keamanan sistem: menjaga keamanan akun, data anggota, privasi, dan pengaturan hak akses.',
      'Inovasi teknologi: merancang AI Assistant, sertifikat digital, absensi, kuis, dan fitur interaktif.',
      'Dukungan teknis: membantu pengurus dan anggota menangani kendala website maupun aplikasi.',
      'Dokumentasi: menyusun panduan penggunaan, catatan pembaruan, dan dokumentasi pengembangan.',
      'Koordinasi: menerima kebutuhan digital dari divisi lain, menyampaikan progres kepada Ketua, dan memberi rekomendasi teknis.',
    ], 'assets/images/marawis_it_company.webp'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Divisi & Struktur Organisasi')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [Color(0xFF123F35), Color(0xFF229B7C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('MARAWIS 26/27', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.6)),
        SizedBox(height: 9),
        Text('Struktur Organisasi', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900)),
        SizedBox(height: 7),
        Text('Empat divisi, satu tujuan: menjaga, menjalankan, dan mengembangkan Marawis.', style: TextStyle(color: Colors.white, height: 1.45)),
      ])),
      const SizedBox(height: 16),
      for (var i=0;i<data.length;i++) _DivisionCard(d:data[i], index:i),
      const SizedBox(height: 8),
      const _DivisionRules(),
      const SizedBox(height: 10),
      const Text('Catatan: bagian ketentuan ini merupakan ringkasan pembagian tugas divisi, dibaca bersama SKHMM dan ketentuan organisasi yang berlaku. Nama singkat seperti Dias dan Fatir ditampilkan sesuai data yang diberikan.', style: TextStyle(fontSize: 11, color: Colors.grey)),
    ]),
  );
}


class _DivisionRules extends StatelessWidget {
  const _DivisionRules();

  static const rules = <(String, String, Color)>[
    ('Ketentuan DPM', 'DPM menilai kualitas, manfaat, dampak, efektivitas, dan kelayakan usulan. Rekomendasi DPM berupa Layak, Layak dengan revisi, atau Tidak layak. DPM menjalankan fungsi pertimbangan dan tidak menggantikan kewenangan penetapan keputusan akhir sesuai SKHMM.', Color(0xFF078A68)),
    ('Ketentuan KPM', 'KPM memeriksa kesesuaian usulan dengan Kebijakan Internal Marawis dan SKHMM, mengawasi pelaksanaan kebijakan yang disahkan, serta memberikan status Sesuai, Perlu Penyesuaian, atau Bertentangan. KPM berfokus pada kepatuhan terhadap aturan.', Color(0xFF1761B7)),
    ('Ketentuan DPPKEHMM', 'DPPKEHMM menjalankan dan mengembangkan kegiatan operasional melalui bidang perkembangan, program, kedisiplinan, evaluasi, humas, dan media. DPPKEHMM dapat memantau serta melaporkan kedisiplinan, tetapi tidak mengambil alih kewenangan penegakan aturan KPM. DPPKEHMM tidak menetapkan atau mengubah kebijakan yang menjadi kewenangan Ketua, DPM, atau KPM dan bertanggung jawab kepada Ketua Marawis.', Color(0xFF172A49)),
    ('Ketentuan Marawis IT Company', 'Marawis IT Company mengembangkan dan memelihara website, aplikasi, infrastruktur, keamanan, dokumentasi, serta dukungan teknis Marawis. Pengembangan fitur dilakukan berdasarkan kebijakan dan keputusan organisasi, menjaga privasi dan data anggota, serta berkoordinasi dengan divisi yang membutuhkan dukungan digital. Marawis IT Company tidak mengambil alih kewenangan penetapan kebijakan organisasi.', Color(0xFF1761B7)),
  ];

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Theme.of(context).dividerColor),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('KETENTUAN & BATAS KEWENANGAN DIVISI', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: .5)),
      const SizedBox(height: 5),
      const Text('Ringkasan ketentuan untuk dibaca seluruh anggota dan pengurus.', style: TextStyle(fontSize: 12, color: Colors.grey)),
      const SizedBox(height: 10),
      for (final rule in rules)
        Container(
          margin: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            color: rule.$3.withOpacity(.055),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: rule.$3.withOpacity(.18)),
          ),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 2),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            title: Text(rule.$1, style: TextStyle(color: rule.$3, fontSize: 13, fontWeight: FontWeight.w900)),
            children: [Text(rule.$2, style: const TextStyle(fontSize: 12.5, height: 1.55))],
          ),
        ),
    ]),
  );
}

class _Division {
  const _Division(this.name,this.shortName,this.focus,this.color,this.icon,this.leader,this.deputy,this.secretary,this.members,this.duties,[this.logo]);
  final String name,shortName,focus,leader,deputy,secretary;
  final Color color; final IconData icon;
  final List<String> members,duties;
  final String? logo;
}

class _DivisionCard extends StatelessWidget {
  const _DivisionCard({required this.d,required this.index});
  final _Division d; final int index;
  Widget person(String role,String name) => Padding(padding: const EdgeInsets.only(bottom:9), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children:[
    SizedBox(width:95,child:Text(role,style:const TextStyle(fontSize:12,color:Colors.grey,fontWeight:FontWeight.w600))),
    const Text(': ',style:TextStyle(fontWeight:FontWeight.w800)),
    Expanded(child:Text(name,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800))),
  ]));
  @override
  Widget build(BuildContext context) {
    final theme=Theme.of(context);
    return Container(margin:const EdgeInsets.only(bottom:14),decoration:BoxDecoration(color:theme.cardColor,borderRadius:BorderRadius.circular(22),border:Border.all(color:theme.dividerColor),boxShadow:const [BoxShadow(color:Color(0x08000000),blurRadius:14,offset:Offset(0,5))]),child:Theme(data:theme.copyWith(dividerColor:Colors.transparent),child:ExpansionTile(
      tilePadding:const EdgeInsets.all(14),childrenPadding:const EdgeInsets.fromLTRB(17,0,17,18),
      leading:Container(width:48,height:48,decoration:BoxDecoration(color:d.color.withOpacity(.10),borderRadius:BorderRadius.circular(15)),child:d.logo == null ? Icon(d.icon,color:d.color,size:26) : ClipRRect(borderRadius:BorderRadius.circular(11),child:Image.asset(d.logo!,fit:BoxFit.contain,width:48,height:48,errorBuilder:(_,__,___)=>Icon(d.icon,color:d.color,size:26)))),
      title:Text(d.shortName,style:TextStyle(color:d.color,fontSize:11,letterSpacing:1.1,fontWeight:FontWeight.w900)),
      subtitle:Padding(padding:const EdgeInsets.only(top:4),child:Text(d.name,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w900,height:1.3))),
      children:[
        Container(width:double.infinity,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:d.color.withOpacity(.07),borderRadius:BorderRadius.circular(15)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('FOKUS DIVISI',style:TextStyle(color:d.color,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1)),
          const SizedBox(height:6),Text(d.focus,style:const TextStyle(fontSize:13,height:1.45,fontWeight:FontWeight.w600)),
        ])),
        const SizedBox(height:16),
        const Align(alignment:Alignment.centerLeft,child:Text('STRUKTUR KEPENGURUSAN',style:TextStyle(fontSize:11,letterSpacing:.8,fontWeight:FontWeight.w900))),
        const SizedBox(height:12),
        person('Ketua',d.leader),person('Wakil Ketua',d.deputy),person('Sekretariat',d.secretary),person('Anggota',d.members.join(', ')),
        const Divider(),const SizedBox(height:10),
        const Align(alignment:Alignment.centerLeft,child:Text('TUGAS & TANGGUNG JAWAB',style:TextStyle(fontSize:11,letterSpacing:.8,fontWeight:FontWeight.w900))),
        const SizedBox(height:10),
        for(var i=0;i<d.duties.length;i++) Padding(padding:const EdgeInsets.only(bottom:10),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Container(width:23,height:23,alignment:Alignment.center,decoration:BoxDecoration(color:d.color.withOpacity(.10),borderRadius:BorderRadius.circular(8)),child:Text('${i+1}',style:TextStyle(color:d.color,fontSize:11,fontWeight:FontWeight.w900))),
          const SizedBox(width:9),Expanded(child:Text(d.duties[i],style:const TextStyle(fontSize:12.5,height:1.5))),
        ])),
      ],
    )));
  }
}