import 'dart:async';
import 'dart:math';
import 'dart:html' as html;
import 'multiplayer_guess_rules.dart';
import 'obby_arena_screen.dart';
import 'package:flutter/services.dart';
import 'package:chess/chess.dart' as chess_lib;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MultiplayerGamesScreen extends StatefulWidget {
  const MultiplayerGamesScreen({super.key, required this.role, required this.soloGame, this.onGameActive});
  final String role;
  final Widget soloGame;
  final ValueChanged<bool>? onGameActive;
  @override State<MultiplayerGamesScreen> createState()=>_MultiplayerGamesScreenState();
}
class _MultiplayerGamesScreenState extends State<MultiplayerGamesScreen>{
  final db=Supabase.instance.client;
  bool get staff=>widget.role=='pengurus'||widget.role=='pembina';
  String? roomId,secretWord;
  Map<String,dynamic>? room;
  List<Map<String,dynamic>> rooms=[],players=[],events=[];
  RealtimeChannel? channel;
  bool busy=false;
  bool showGameIntro=false;
  Timer? _gameClock;
  Timer? _syncClock;
  bool _refreshing=false;
  bool _timeoutHandled=false;
  bool _rotatingDraw=false;
  bool _processingChess=false;
  String? _selectedChessSquare;
  Color brushColor=const Color(0xFF167D68);
  double brushSize=5;
  bool eraser=false;
  final guess=TextEditingController();
  final questions=<Map<String,dynamic>>[
    {'q':'Apa fungsi utama hajir dalam permainan marawis?','a':['Menjaga ketukan dasar','Mengatur kostum','Membuka acara','Mengatur mikrofon'],'c':0},
    {'q':'Sikap penting saat bermain bersama?','a':['Bermain sendiri','Saling mendengarkan','Mendahului semua','Mengabaikan aba-aba'],'c':1},
    {'q':'Sebelum tampil, kelompok sebaiknya...','a':['Tidak latihan','Menyamakan tempo','Mengubah lagu','Datang terlambat'],'c':1},
    {'q':'Darbuka dimainkan dengan cara...','a':['Dipukul tangan','Ditiup','Digesek','Dipetik'],'c':0},
    {'q':'Jika tempo tidak sama, pemain harus...','a':['Tetap sendiri','Mendengarkan pemimpin tempo','Mempercepat sendiri','Berhenti mendadak'],'c':1},
    {'q':'Apa tujuan utama latihan bersama?','a':['Mencari siapa paling hebat','Membangun kekompakan','Mengurangi waktu tampil','Menghindari evaluasi'],'c':1},
    {'q':'Apa yang perlu dilakukan saat salah masuk ketukan?','a':['Tetap tenang dan kembali mengikuti irama','Berhenti lalu pulang','Menyalahkan pemain lain','Mempercepat semua pukulan'],'c':0},
    {'q':'Siapa yang memberi aba-aba awal dan akhir penampilan?','a':['Penonton','Pemimpin/dirigen kelompok','Petugas dokumentasi','Siapa saja secara acak'],'c':1},
    {'q':'Mengapa alat musik perlu dirawat?','a':['Agar terlihat mahal','Agar awet dan tetap layak dimainkan','Supaya lebih berat','Agar tidak dipakai latihan'],'c':1},
    {'q':'Apa sikap terbaik ketika teman sedang mendapat giliran?','a':['Mengganggu','Mendengarkan dan menghargai','Menertawakan','Berbicara keras'],'c':1},
    {'q':'Ketika jadwal latihan berubah, anggota sebaiknya...','a':['Mengabaikan kabar','Mengecek informasi resmi','Menyebarkan rumor','Datang kapan saja'],'c':1},
    {'q':'Apa arti menjaga dinamika musik?','a':['Mengatur keras-lembut permainan','Mengganti semua alat','Memainkan nada secara acak','Mempercepat lagu terus-menerus'],'c':0},
    {'q':'Apa yang harus diperhatikan saat berpindah formasi?','a':['Keamanan dan aba-aba','Kecepatan berlari','Meninggalkan alat','Berjalan tanpa melihat sekitar'],'c':0},
    {'q':'Mengapa pemain perlu memahami lagu sebelum tampil?','a':['Agar bisa mengikuti struktur dan perubahan bagian','Agar tidak perlu latihan','Agar bebas mengubah tempo','Agar tampil lebih cepat selesai'],'c':0},
    {'q':'Apa tindakan tepat jika alat mengalami kendala?','a':['Memaksakan sampai rusak','Melapor kepada penanggung jawab','Menyembunyikannya','Melempar alat'],'c':1},
    {'q':'Apa yang dimaksud kekompakan dalam tim?','a':['Semua bermain sesuka hati','Saling menyesuaikan dan bekerja sama','Hanya mengikuti pemain terkuat','Tidak perlu komunikasi'],'c':1},
    {'q':'Saat menerima kritik setelah tampil, sebaiknya...','a':['Menolak semuanya','Mendengarkan dan mengevaluasi','Menyalahkan penonton','Menghindari latihan berikutnya'],'c':1},
    {'q':'Apa manfaat pemanasan sebelum bermain?','a':['Membantu kesiapan tubuh dan tangan','Mengganti latihan inti','Membuat alat lebih keras','Mempercepat acara'],'c':0},
    {'q':'Bagaimana cara menjaga suasana latihan tetap positif?','a':['Saling menghargai dan memberi dukungan','Mengejek kesalahan','Membandingkan anggota','Mengabaikan anggota baru'],'c':0},
    {'q':'Apa yang sebaiknya dilakukan setelah penampilan selesai?','a':['Meninggalkan alat begitu saja','Merapikan alat dan melakukan evaluasi','Langsung membubarkan diri tanpa koordinasi','Menyalahkan tim'],'c':1},
    {'q':"Apa nama alat musik yang umum menjadi bagian dari kelompok marawis?",'a':["Rebana","Biola","Saksofon","Piano"],'c':0,'category':"Alat musik"},
    {'q':"Dalam kelompok, apa fungsi pemain bass?",'a':["Memberi dasar ritmis","Mengatur lampu","Membaca pengumuman","Merekam video"],'c':0,'category':"Alat musik"},
    {'q':"Apa yang dimaksud tempo dalam musik?",'a':["Kecepatan ketukan","Warna kostum","Jumlah penonton","Ukuran panggung"],'c':0,'category':"Musik"},
    {'q':"Mengapa pemain perlu menghitung ketukan?",'a':["Agar masuk dan berhenti bersama","Agar tampil lebih lama","Agar bebas mengubah lagu","Agar tidak perlu aba-aba"],'c':0,'category':"Musik"},
    {'q':"Apa arti dinamika forte?",'a':["Dimainkan keras","Dimainkan sangat pelan","Dihentikan","Dipercepat"],'c':0,'category':"Musik"},
    {'q':"Apa arti dinamika piano dalam musik?",'a':["Dimainkan lembut","Dimainkan keras","Dimainkan makin cepat","Dimainkan tanpa irama"],'c':0,'category':"Musik"},
    {'q':"Apa yang sebaiknya dilakukan sebelum meminjam alat?",'a':["Meminta izin penanggung jawab","Langsung mengambil","Menyembunyikan alat","Membawa pulang tanpa kabar"],'c':0,'category':"Peralatan"},
    {'q':"Setelah memakai alat, kita harus...",'a':["Mengembalikan dan merapikannya","Meninggalkannya di lantai","Menumpuk sembarangan","Memberikannya ke orang lain"],'c':0,'category':"Peralatan"},
    {'q':"Jika ada anggota baru belum memahami pola, sikap terbaik adalah...",'a':["Membantu menjelaskan","Mengejeknya","Mengabaikannya","Melarang ikut latihan"],'c':0,'category':"Kerja sama"},
    {'q':"Apa manfaat evaluasi setelah latihan?",'a':["Mengetahui hal yang perlu diperbaiki","Mencari kambing hitam","Mengurangi kekompakan","Mengganti semua anggota"],'c':0,'category':"Kerja sama"},
    {'q':"Ketika pemimpin memberi aba-aba, anggota sebaiknya...",'a':["Memperhatikan dan mengikuti","Tetap berbicara","Bermain sesuka hati","Mengabaikannya"],'c':0,'category':"Disiplin"},
    {'q':"Apa contoh tanggung jawab anggota?",'a':["Hadir sesuai jadwal dan memberi kabar jika berhalangan","Datang kapan saja","Meminjam alat tanpa izin","Meninggalkan tugas"],'c':0,'category':"Disiplin"},
    {'q':"Jika dua anggota berbeda pendapat, sebaiknya...",'a':["Berdiskusi dengan saling menghormati","Saling menyalahkan","Membuat kelompok sendiri","Menghentikan latihan selamanya"],'c':0,'category':"Kerja sama"},
    {'q':"Apa arti solidaritas dalam tim?",'a':["Saling mendukung dan peduli","Bersaing dengan menjatuhkan","Bekerja sendiri","Menghindari komunikasi"],'c':0,'category':"Kerja sama"},
    {'q':"Mengapa komunikasi penting saat tampil?",'a':["Agar koordinasi berjalan baik","Agar semua bermain berbeda","Agar aba-aba tidak terdengar","Agar latihan berhenti"],'c':0,'category':"Kerja sama"},
    {'q':"Apa yang harus dilakukan jika terlambat latihan?",'a':["Memberi kabar dan meminta arahan","Masuk tanpa izin lalu mengganggu","Menyalahkan teman","Tidak perlu memberi tahu"],'c':0,'category':"Disiplin"},
    {'q':"Sikap yang tepat saat menerima tugas kepanitiaan adalah...",'a':["Menjalankan tugas dengan tanggung jawab","Mengabaikan sampai diingatkan","Melimpahkan semuanya","Menghilang saat acara"],'c':0,'category':"Organisasi"},
    {'q':"Notulen rapat berguna untuk...",'a':["Mencatat pembahasan dan keputusan","Menghias ruangan","Menggantikan daftar hadir","Mengatur suara alat"],'c':0,'category':"Organisasi"},
    {'q':"Apa tujuan pembagian tugas dalam acara?",'a':["Pekerjaan lebih teratur dan jelas","Semua orang mengerjakan hal yang sama","Tidak ada yang bertanggung jawab","Acara berjalan tanpa koordinasi"],'c':0,'category':"Organisasi"},
    {'q':"Jika informasi kegiatan berubah, anggota sebaiknya...",'a':["Memeriksa pengumuman resmi terbaru","Mengikuti kabar yang belum jelas","Menyebarkan dugaan","Mengabaikan perubahan"],'c':0,'category':"Organisasi"},
    {'q':"Sikap jujur saat melakukan kesalahan adalah...",'a':["Mengakui dan memperbaikinya","Menyalahkan orang lain","Menyembunyikan semuanya","Menghapus bukti"],'c':0,'category':"Karakter"},
    {'q':"Menghargai perbedaan pendapat berarti...",'a':["Mendengarkan tanpa merendahkan","Memaksa semua setuju","Menertawakan pendapat","Tidak memberi kesempatan bicara"],'c':0,'category':"Karakter"},
    {'q':"Contoh sikap amanah adalah...",'a':["Menjaga kepercayaan dan menjalankan tugas","Mengingkari janji","Mengabaikan titipan","Menggunakan barang tanpa izin"],'c':0,'category':"Karakter"},
    {'q':"Apa makna disiplin waktu?",'a':["Menghargai waktu dan hadir sesuai jadwal","Datang sesuka hati","Menunda semua tugas","Pulang sebelum kegiatan selesai"],'c':0,'category':"Karakter"},
    {'q':"Saat teman sedang berbicara, kita sebaiknya...",'a':["Mendengarkan dengan baik","Memotong terus-menerus","Bermain sendiri","Mengejek ucapannya"],'c':0,'category':"Karakter"},
    {'q':"Apa yang dimaksud musyawarah?",'a':["Membahas persoalan untuk mencapai keputusan bersama","Memaksakan kehendak","Memilih tanpa mendengar pendapat","Menghindari masalah"],'c':0,'category':"Karakter"},
    {'q':"Berapa hasil 12 × 8?",'a':["96","86","108","ан"],'c':0,'category':"Logika"},
    {'q':"Jika latihan dimulai pukul 15.30 dan berlangsung 90 menit, selesai pukul...",'a':["17.00","16.00","16.30","17.30"],'c':0,'category':"Logika"},
    {'q':"Urutan angka 2, 4, 8, 16, ... berikutnya adalah...",'a':["32","24","18","20"],'c':0,'category':"Logika"},
    {'q':"Jika satu tim berisi 5 orang dan ada 4 tim, jumlah anggota seluruhnya...",'a':["20","15","25","10"],'c':0,'category':"Logika"},
    {'q':"Apa ibu kota Indonesia?",'a':["Jakarta","Bandung","Surabaya","Medan"],'c':0,'category':"Pengetahuan umum"},
    {'q':"Planet yang dikenal sebagai Planet Merah adalah...",'a':["Mars","Venus","Jupiter","Saturnus"],'c':0,'category':"Pengetahuan umum"},
    {'q':"Alat untuk mengukur suhu disebut...",'a':["Termometer","Barometer","Kompas","Stopwatch"],'c':0,'category':"Pengetahuan umum"},
    {'q':"Dalam satu jam terdapat berapa menit?",'a':["60","30","90","100"],'c':0,'category':"Pengetahuan umum"},
    {'q':"Apa nama proses tumbuhan membuat makanan dengan bantuan cahaya?",'a':["Fotosintesis","Evaporasi","Kondensasi","Fermentasi"],'c':0,'category':"Pengetahuan umum"},
    {'q':"Apa nama arah mata angin yang berlawanan dengan utara?",'a':["Selatan","Timur","Barat","Tenggara"],'c':0,'category':"Pengetahuan umum"},
    {'q':"Sikap tabayyun mengajarkan kita untuk...",'a':["Memeriksa kebenaran informasi","Langsung menyebarkan kabar","Memercayai semua rumor","Mengabaikan fakta"],'c':0,'category':"Keislaman"},
    {'q':"Sebelum memulai kegiatan yang baik, umat Islam dianjurkan...",'a':["Berdoa","Berlomba menyalahkan","Mengabaikan niat","Menunda tanpa alasan"],'c':0,'category':"Keislaman"},
    {'q':"Apa makna ukhuwah?",'a':["Persaudaraan","Persaingan","Perpecahan","Perdebatan"],'c':0,'category':"Keislaman"},
    {'q':"Sikap amanah dalam kehidupan sehari-hari ditunjukkan dengan...",'a':["Menjaga titipan","Membocorkan rahasia orang","Mengambil hak teman","Mengingkari tanggung jawab"],'c':0,'category':"Keislaman"},
    {'q':"Ketika berbeda pendapat, adab yang baik adalah...",'a':["Bersikap santun","Menghina","Meninggikan suara","Memutus pertemanan"],'c':0,'category':"Keislaman"},
  ];
  final words=['REBANA','MARAWIS','KOMPAK','HAJIR','DARBUKA','LATIHAN','PANGGUNG','IRAMA','BEDUG','KARAKTER','SEPATU','PAYUNG','SEKOLAH','BUKU','PENSIL','KAMERA','KIPAS','JENDELA','SEPEDA','BOLA','KUCING','KELINCI','PISANG','SEMANGKA','KOPI','ROTI','JAM','KALENDER','KURSI','MEJA','TAS','TOPI','KACAMATA','SENDOK','GARPU','PIRING','BOTOL','PESAWAT','KERETA','KAPAL','GITAR','DRUM','MIKROFON','BENDERA','MASJID','BINTANG','BULAN','MATAHARI','GUNUNG','PANTAI','POHON','BUNGA','KOMPUTER','TELEPON','KUNCI','KADO','LILIN'];
  final wordChallenges=[
    {'word':'REBANA','clue':'Alat musik pukul yang sering dipakai dalam marawis','emoji':'🥁🎶'},
    {'word':'DARBUKA','clue':'Alat musik berbentuk piala yang dimainkan dengan tangan','emoji':'🥁🏆'},
    {'word':'KOMPAS','clue':'Alat penunjuk arah','emoji':'🧭🗺️'},
    {'word':'SEPEDA','clue':'Kendaraan roda dua yang dikayuh','emoji':'🚲💨'},
    {'word':'MATAHARI','clue':'Benda langit yang menyinari bumi pada siang hari','emoji':'☀️🌍'},
    {'word':'KELINCI','clue':'Hewan bertelinga panjang yang suka wortel','emoji':'🐰🥕'},
    {'word':'PAYUNG','clue':'Benda yang dipakai saat hujan','emoji':'🌧️☂️'},
    {'word':'KAMERA','clue':'Alat untuk mengambil foto','emoji':'📷✨'},
    {'word':'MIKROFON','clue':'Alat untuk memperkuat suara','emoji':'🎤🔊'},
    {'word':'PESAWAT','clue':'Kendaraan yang terbang di udara','emoji':'✈️☁️'},
    {'word':'BINTANG','clue':'Benda langit yang tampak berkelap-kelip malam hari','emoji':'🌌⭐'},
    {'word':'MASJID','clue':'Tempat umat Islam melaksanakan salat berjamaah','emoji':'🕌🤲'},
    {'word':'PANGGUNG','clue':'Tempat para pemain tampil di depan penonton','emoji':'🎭🎤'},
    {'word':'KALENDER','clue':'Benda untuk melihat tanggal dan hari','emoji':'📅🗓️'},
    {'word':'KOMPUTER','clue':'Perangkat elektronik untuk mengolah informasi','emoji':'💻⌨️'},
    {'word':'SEMANGKA','clue':'Buah besar berkulit hijau dan berdaging merah','emoji':'🍉🌱'},
    {'word':'GUNUNG','clue':'Bentang alam tinggi yang menjulang','emoji':'⛰️🌲'},
    {'word':'JENDELA','clue':'Bagian rumah untuk melihat ke luar','emoji':'🏠🪟'},
    {'word':'BENDERA','clue':'Kain lambang negara yang dikibarkan','emoji':'🇮🇩🚩'},
    {'word':'MIKROSKOP','clue':'Alat untuk melihat benda yang sangat kecil','emoji':'🔬🧫'},
  ];
  List<List<Offset>> localStrokes=[];
  List<Offset> activeStroke=[];
  @override void initState(){super.initState();loadRooms();}
  @override void dispose(){channel?.unsubscribe();_gameClock?.cancel();_syncClock?.cancel();guess.dispose();super.dispose();}
  void msg(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
  Future<String> displayName()async{
    final id=db.auth.currentUser!.id;
    final p=await db.from('profiles').select('full_name').eq('id',id).maybeSingle();
    return (p?['full_name']??db.auth.currentUser?.email?.split('@').first??'Pemain').toString();
  }
  Future<void> loadRooms()async{
    try{final x=await db.from('multiplayer_rooms').select('id,room_code,game_type,host_id,status,max_players').eq('status','waiting').order('created_at',ascending:false);if(mounted)setState(()=>rooms=List<Map<String,dynamic>>.from(x));}
    catch(e){msg('Room gagal dimuat: '+e.toString());}
  }
  Future<String?> chooseObbyMap()async{
    const choices=<Map<String,String>>[
      {'id':'neon_city','name':'NEON CITY','detail':'Kota futuristik penuh cahaya neon','emoji':'🌃'},
      {'id':'jungle_ruins','name':'JUNGLE RUINS','detail':'Kuil kuno di tengah hutan','emoji':'🌴'},
      {'id':'candy_canyon','name':'CANDY CANYON','detail':'Lintasan warna-warni di lembah permen','emoji':'🍬'},
      {'id':'sky_islands','name':'SKY ISLANDS','detail':'Pulau terapung di atas awan','emoji':'☁️'},
      {'id':'lava_core','name':'LAVA CORE','detail':'Arena vulkanik bercahaya','emoji':'🌋'},
      {'id':'ice_kingdom','name':'ICE KINGDOM','detail':'Kerajaan es dan kristal','emoji':'❄️'},
    ];
    return showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Pilih map Obby Arena 3D'),
      content:SizedBox(width:double.maxFinite,child:ListView(shrinkWrap:true,children:[
        for(final m in choices)ListTile(
          leading:Text(m['emoji']!,style:const TextStyle(fontSize:25)),
          title:Text(m['name']!,style:const TextStyle(fontWeight:FontWeight.w900)),
          subtitle:Text(m['detail']!),
          onTap:()=>Navigator.pop(ctx,m['id']),
        ),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('BATAL'))],
    ));
  }
  Future<void> createRoom(String game)async{
    if(!staff)return;
    try{
      final mapId=game=='obby_arena'?await chooseObbyMap():null;
      if(game=='obby_arena'&&mapId==null)return;
      if(!mounted)return;
      final code=List.generate(6,(_)=>Random.secure().nextInt(10)).join();
      final x=await db.from('multiplayer_rooms').insert({
        'room_code':code,'game_type':game,'host_id':db.auth.currentUser!.id,
        'max_players':game=='marawis_chess'?2:game=='obby_arena'?30:50,
        'game_state':game=='obby_arena'?{'map_id':mapId}:{},
      }).select().single();
      _enterImmersiveMode();
      await enter(Map<String,dynamic>.from(x));
    }catch(e){msg('Gagal membuat room: '+e.toString());}
  }
  Future<void> joinCode()async{
    final c=TextEditingController();
    final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Masukkan kode room'),content:TextField(controller:c,maxLength:6,keyboardType:TextInputType.number,decoration:const InputDecoration(hintText:'6 digit kode')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:const Text('Gabung'))]));
    c.dispose();if(value==null||value.length!=6)return;
    try{final x=await db.from('multiplayer_rooms').select().eq('room_code',value).eq('status','waiting').maybeSingle();if(x==null){msg('Room tidak ditemukan atau sudah dimulai.');return;}await enter(Map<String,dynamic>.from(x));}
    catch(e){msg('Tidak bisa bergabung: '+e.toString());}
  }
  Future<void> enter(Map<String,dynamic> r)async{
    try{
      final uid=db.auth.currentUser!.id;
      final old=await db.from('multiplayer_players').select('id').eq('room_id',r['id']).eq('user_id',uid).maybeSingle();
      if(old==null){
        final current=await db.from('multiplayer_players').select('id').eq('room_id',r['id']);
        final cap=r['game_type']=='marawis_chess'?2:r['game_type']=='obby_arena'?30:((r['max_players'] as num?)?.toInt()??50).clamp(1,50);
        if(current.length>=cap){msg('Room sudah penuh (maksimal '+cap.toString()+' pemain).');return;}
        await db.from('multiplayer_players').insert({'room_id':r['id'],'user_id':uid,'display_name':await displayName()});
      }
      if(!mounted)return;setState(()=>roomId=r['id'].toString());widget.onGameActive?.call(true);_enterImmersiveMode();await refreshRoom();subscribeRoom();
    }catch(e){msg('Gagal masuk room: '+e.toString());}
  }
  void subscribeRoom(){
    channel?.unsubscribe();final id=roomId;if(id==null)return;
    channel=db.channel('marawis-mp-'+id)
      ..onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'multiplayer_rooms',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'id',value:id),callback:(_)=>refreshRoom())
      ..onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'multiplayer_players',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'room_id',value:id),callback:(_)=>refreshRoom())
      ..onPostgresChanges(event:PostgresChangeEvent.all,schema:'public',table:'multiplayer_events',filter:PostgresChangeFilter(type:PostgresChangeFilterType.eq,column:'room_id',value:id),callback:(_)=>refreshRoom())
      ..subscribe();
    _syncClock?.cancel();
    _syncClock=Timer.periodic(const Duration(milliseconds:1400),(_)=>refreshRoom());
  }
  Future<void> refreshRoom()async{
    final id=roomId;if(id==null||_refreshing)return;
    _refreshing=true;
    try{
      final x=await Future.wait([db.from('multiplayer_rooms').select().eq('id',id).single(),db.from('multiplayer_players').select().eq('room_id',id).order('joined_at'),db.from('multiplayer_events').select().eq('room_id',id).order('id')]);
      if(!mounted)return;
      final nextRoom=Map<String,dynamic>.from(x[0] as Map);
      final justStarted=room?["status"]!="playing"&&nextRoom["status"]=="playing";
      final previousGameState=room?['game_state'];
      final previousDrawer=previousGameState is Map ? previousGameState['drawer_id']?.toString() : null;
      final nextGameState=nextRoom['game_state'];
      final nextDrawer=nextGameState is Map ? nextGameState['drawer_id']?.toString() : null;
      final uid=db.auth.currentUser?.id;
      if(nextDrawer!=null&&nextDrawer!=previousDrawer&&nextDrawer==uid){secretWord=words[Random.secure().nextInt(words.length)];localStrokes=[];activeStroke=[];Future.microtask(()=>emit('clear',{}));}
      setState(() {
        room=nextRoom;
        players=List<Map<String,dynamic>>.from(x[1] as List);
        events=List<Map<String,dynamic>>.from(x[2] as List);
        if(justStarted)showGameIntro=true;
      });
      if(nextRoom['status']=='playing'&&['draw_guess','word_guess','word_scramble','emoji_guess','marawis_chess','obby_arena'].contains(nextRoom['game_type']))_startGameClock();else {_gameClock?.cancel();_gameClock=null;}
      if(nextRoom['status']=='playing'&&nextRoom['game_type']=='draw_guess'&&nextDrawer==uid&&secretWord!=null){
        final allEvents=x[2] as List;
        final currentRound=((nextGameState is Map ? nextGameState['round'] : null) as num?)?.toInt()??0;
        // Guess eligibility resets for every drawing round, not for the whole room.
        final acceptedTargets=allEvents.where((e)=>e['event_type']=='guess'&&e['payload'] is Map&&e['payload']['accepted']==true&&(e['payload']['round'] as num?)?.toInt()==currentRound).map((e)=>e['payload']['target']?.toString()).whereType<String>().toSet();
        final secret=normalizeDrawGuess(secretWord!);
        final correct=allEvents.where((e){
          if(e['event_type']!='guess'||e['payload'] is! Map||e['payload']['accepted']==true||e['actor_id']==uid)return false;
          final text=normalizeDrawGuess(e['payload']['text']?.toString()??'');
          return text==secret&&!acceptedTargets.contains(e['actor_id'].toString());
        }).toList();
        if(correct.isNotEmpty){final winner=correct.first['actor_id'].toString();Future.microtask(()=>emit('guess',acceptedDrawGuessPayload(targetId:winner,round:currentRound)));}
      }
      if(host&&nextRoom['game_type']=='marawis_chess'&&!_processingChess){Future.microtask(()=>_processChessMoves(nextRoom,List<Map<String,dynamic>>.from(x[2] as List)));}
      if(host&&nextRoom['game_type']=='draw_guess'&&!_rotatingDraw){
        final gs=Map<String,dynamic>.from(nextRoom['game_state']??{});
        final processed=(gs['last_rotation_event_id'] as num?)?.toInt()??0;
        final currentRound=(gs['round'] as num?)?.toInt()??0;
        final accepted=(x[2] as List).where((e)=>e['event_type']=='guess'&&e['payload'] is Map&&e['payload']['accepted']==true&&(e['payload']['round'] as num?)?.toInt()==currentRound&&((e['id'] as num?)?.toInt()??0)>processed).toList();
        if(accepted.isNotEmpty){
          final event=accepted.first;
          final target=event['payload']['target']?.toString();
          final eventId=(event['id'] as num?)?.toInt()??processed;
          if(target!=null&&target!=gs['drawer_id']?.toString()){_rotatingDraw=true;Future.microtask(()async{await updateState({...gs,'drawer_id':target,'round':((gs['round'] as num?)?.toInt()??0)+1,'last_rotation_event_id':eventId,'phase':'draw'});_rotatingDraw=false;});}
        }
      }
      if(host&&['word_guess','word_scramble','emoji_guess'].contains(nextRoom['game_type'])){
        final gs=Map<String,dynamic>.from(nextRoom['game_state']??{});
        final round=(gs['round'] as num?)?.toInt()??0;
        final answer=(gs['answer']??'').toString().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'),'');
        final correct=(x[2] as List).where((e){if(e['event_type']!='word_answer'||e['payload'] is! Map||e['payload']['round']!=round)return false;return (e['payload']['text']??'').toString().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'),'')==answer;}).toList();
        if(correct.isNotEmpty&&!_rotatingDraw){_rotatingDraw=true;Future.microtask(()async{final next=round+1;if(next>=10){await finish();}else{await updateState(_newWordRound(nextRoom['game_type'].toString(),next));}_rotatingDraw=false;});}
      }
      if(justStarted)Future.delayed(const Duration(milliseconds:1700),(){
        if(mounted)setState(()=>showGameIntro=false);
      });
    }catch(e){msg('Sinkronisasi gagal: '+e.toString());}
    finally{_refreshing=false;}
  }
  bool get host=>room?['host_id']==db.auth.currentUser?.id;
  Map<String,dynamic> get state=>Map<String,dynamic>.from(room?['game_state']??{});
  DateTime? get _drawEndsAt {
    final raw=state['started_at']?.toString();
    final started=raw==null?null:DateTime.tryParse(raw)?.toLocal();
    if(started==null)return null;
    final seconds=(state['duration_seconds'] as num?)?.toInt()??480;
    return started.add(Duration(seconds:seconds));
  }
  int get _drawSecondsLeft {
    final end=_drawEndsAt;
    if(end==null)return 480;
    return end.difference(DateTime.now()).inSeconds.clamp(0,480);
  }
  void _startGameClock(){
    if(_gameClock!=null)return;
    _gameClock=Timer.periodic(const Duration(seconds:1),(_){
      if(!mounted)return;
      setState((){});
      if(room?['game_type']=='draw_guess'&&_drawSecondsLeft<=0&&host&&!_timeoutHandled){_timeoutHandled=true;finish();}
      if(room?['game_type']=='marawis_chess'&&_chessSecondsLeft<=0&&host&&!_timeoutHandled){_timeoutHandled=true;finish();}
      if(room?['game_type']=='obby_arena'&&host){final started=DateTime.tryParse(state['started_at']?.toString()??'');if(started!=null&&DateTime.now().toUtc().difference(started.toUtc()).inSeconds>=120&&!_timeoutHandled){_timeoutHandled=true;finish();}}
      if(['word_guess','word_scramble','emoji_guess'].contains(room?['game_type'])&&_wordSecondsLeft<=0&&host&&!_timeoutHandled){_timeoutHandled=true;final round=(state['round'] as num?)?.toInt()??0;Future.microtask(()async{if(round>=9){await finish();}else{await updateState(_newWordRound(room!['game_type'].toString(),round+1));}_timeoutHandled=false;});}
    });
  }
  String _formatClock(int seconds)=>(seconds~/60).toString().padLeft(2,'0')+':'+(seconds%60).toString().padLeft(2,'0');
  int get _chessSecondsLeft{final started=DateTime.tryParse(state['turn_started_at']?.toString()??'');if(started==null)return 300;return (300-DateTime.now().toUtc().difference(started.toUtc()).inSeconds).clamp(0,300);}
  int get _wordSecondsLeft{final started=DateTime.tryParse(state['round_started_at']?.toString()??'');if(started==null)return 45;return (45-DateTime.now().toUtc().difference(started.toUtc()).inSeconds).clamp(0,45);}
  Map<String,dynamic> _newWordRound(String type,int round){final item=wordChallenges[Random.secure().nextInt(wordChallenges.length)];final answer=item['word']!.toString();final letters=answer.split('')..shuffle(Random.secure());return {'round':round,'phase':'guess','answer':answer,'clue':item['clue'],'emoji':item['emoji'],'scrambled':letters.join(''),'round_started_at':DateTime.now().toUtc().toIso8601String()};}
  Future<void> emit(String type,Map<String,dynamic> payload)async{
    try{await db.from('multiplayer_events').insert({'room_id':roomId,'actor_id':db.auth.currentUser!.id,'event_type':type,'payload':payload});}
    catch(e){msg('Aksi gagal: '+e.toString());}
  }
  Future<void> updateState(Map<String,dynamic> s,{String? status})async{
    if(!host)return;final p=<String,dynamic>{'game_state':s};if(status!=null)p['status']=status;
    try{await db.from('multiplayer_rooms').update(p).eq('id',roomId!);await refreshRoom();}catch(e){msg('Update game gagal: '+e.toString());}
  }
  Future<void> start()async{
    if(!host)return;final type=room!['game_type'];
    final s=<String,dynamic>{'round':0,'phase':type=='quiz_arena'?'quiz':type=='who_leader'?'vote':'draw'};
    if(type=='quiz_arena'){
      final order=List<int>.generate(questions.length,(i)=>i)..shuffle(Random.secure());
      s['question_order']=order.take(20).toList();
      s['answer_orders']=(s['question_order'] as List).map((_)=>[0,1,2,3]..shuffle(Random.secure())).toList();
    }
    if(type=='draw_guess'){secretWord=words[Random.secure().nextInt(words.length)];s['drawer_id']=db.auth.currentUser!.id;s['started_at']=DateTime.now().toUtc().toIso8601String();s['duration_seconds']=480;s['last_rotation_event_id']=0;_timeoutHandled=false;}
    if(['word_guess','word_scramble','emoji_guess'].contains(type))s.addAll(_newWordRound(type,0));
    if(type=='marawis_chess'){
      if(players.length<2){msg('Catur butuh 2 pemain. Undang satu teman dulu!');return;}
      final opponent=players.firstWhere((p)=>p['user_id']!=db.auth.currentUser!.id);
      s.addAll({'fen':chess_lib.Chess().fen,'white_id':db.auth.currentUser!.id,'black_id':opponent['user_id'],'turn_started_at':DateTime.now().toUtc().toIso8601String(),'last_chess_event_id':0,'move_log':[],'phase':'playing'});
      _timeoutHandled=false;
    }
    if(type=='reaction_rush'){s['tap_open']=false;s['round']=0;}
    if(type=='obby_arena'){s.addAll({'phase':'race','started_at':DateTime.now().toUtc().toIso8601String(),'duration_seconds':120,'course_version':2,'map_id':state['map_id']??'neon_city'});_timeoutHandled=false;}
    if(type=='this_or_that'){s['round']=0;}
    await updateState(s,status:'playing');
  }
  void _enterImmersiveMode(){
    try{SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);}catch(_){}
    try{html.document.documentElement?.requestFullscreen();}catch(_){}
  }
  void _exitImmersiveMode(){
    try{if(html.document.fullscreenElement!=null)html.document.exitFullscreen();}catch(_){}
    try{SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);}catch(_){}
  }
  Future<void> leave()async{
    final id=roomId;if(id==null)return;
    try{if(host)await db.from('multiplayer_rooms').update({'status':'finished','game_state':{...state,'phase':'finished'}}).eq('id',id);await db.from('multiplayer_players').delete().eq('room_id',id).eq('user_id',db.auth.currentUser!.id);}catch(_){}
    await channel?.unsubscribe();_gameClock?.cancel();_gameClock=null;_syncClock?.cancel();_syncClock=null;_exitImmersiveMode();if(mounted)setState(() { roomId=null; room=null; players=[]; events=[]; secretWord=null; activeStroke=[]; });widget.onGameActive?.call(false);loadRooms();
  }
  Future<void> finish()async=>updateState({...state,'phase':'finished'},status:'finished');
  String title(String key)=>key=='quiz_arena'?'Marawis Quiz Arena':key=='who_leader'?'Who Is The Leader?':key=='reaction_rush'?'Reaction Rush':key=='this_or_that'?'This or That':key=='word_guess'?'Tebak Kata':key=='word_scramble'?'Susun Huruf':key=='emoji_guess'?'Tebak Emoji':key=='marawis_chess'?'Marawis Chess Arena':key=='obby_arena'?'Marawis Obby Arena':'Draw & Guess';
  Map<String,dynamic> player(String id)=>players.firstWhere((p)=>p['user_id']==id,orElse:()=>{});
  String playerName(String id)=>(player(id)['display_name']??'Pemain').toString();
  int score(String id){if(room?['game_type']=='obby_arena'){final p=player(id);final saved=(p['score'] as num?)?.toInt()??0;if(p['obby_finished_at']!=null)return saved;return (((p['obby_progress'] as num?)?.toDouble()??0)*500).round();}return events.where((e){if(e['event_type']=='word_answer'&&e['actor_id']==id&&e['payload']['correct']==true)return true;if(e['event_type']=='reaction_tap'&&e['actor_id']==id)return true;if(e['event_type']=='answer'&&e['actor_id']==id){final round=(e['payload']['round'] as num?)?.toInt()??-1;final choice=(e['payload']['choice'] as num?)?.toInt()??-1;final order=state['question_order'] is List?List<int>.from(state['question_order'] as List):List<int>.generate(questions.length,(i)=>i);final qIndex=round>=0&&round<order.length?order[round]:-1;final answerOrders=state['answer_orders'] is List?state['answer_orders'] as List:[];final answerOrder=round>=0&&round<answerOrders.length?List<int>.from(answerOrders[round] as List):[0,1,2,3];return qIndex>=0&&qIndex<questions.length&&choice>=0&&choice<answerOrder.length&&answerOrder[choice]==questions[qIndex]['c'];}return e['event_type']=='guess'&&e['payload']['accepted']==true&&e['payload']['target']==id;}).length*10;}
  Widget cardGame(String key,String name,String detail,IconData icon){
    final colors=key=='quiz_arena'?const [Color(0xFF6B4EFF),Color(0xFFAA55E8)]:key=='who_leader'?const [Color(0xFF087E8B),Color(0xFF35B6A4)]:key=='obby_arena'?const [Color(0xFF087E8B),Color(0xFF39B86A)]:const [Color(0xFFE46C32),Color(0xFFF2B544)];
    return Container(
      margin:const EdgeInsets.only(bottom:12),
      decoration:BoxDecoration(gradient:LinearGradient(colors:colors),borderRadius:BorderRadius.circular(22),boxShadow:[BoxShadow(color:colors.first.withOpacity(.22),blurRadius:16,offset:const Offset(0,7))]),
      child:Material(color:Colors.transparent,borderRadius:BorderRadius.circular(22),child:InkWell(borderRadius:BorderRadius.circular(22),onTap:staff?()=>createRoom(key):joinCode,child:Padding(padding:const EdgeInsets.all(17),child:Row(children:[
        Container(width:58,height:58,decoration:BoxDecoration(color:Colors.white.withOpacity(.19),borderRadius:BorderRadius.circular(18)),child:Icon(icon,color:Colors.white,size:31)),
        const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(name,style:const TextStyle(color:Colors.white,fontSize:16,fontWeight:FontWeight.w900)),
          const SizedBox(height:4),Text(detail,style:const TextStyle(color:Colors.white70,fontSize:12)),
          const SizedBox(height:9),Text(staff?'BUAT ROOM  →':'LIHAT & GABUNG  →',style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.1)),
        ])),
        const Icon(Icons.play_circle_fill_rounded,color:Colors.white,size:34),
      ])))));
  }
  @override Widget build(BuildContext context){
    if(roomId!=null)return AnimatedSwitcher(duration:const Duration(milliseconds:650),switchInCurve:Curves.easeOutCubic,switchOutCurve:Curves.easeInCubic,transitionBuilder:(child,animation)=>FadeTransition(opacity:animation,child:SlideTransition(position:Tween<Offset>(begin:const Offset(0,.05),end:Offset.zero).animate(animation),child:child)),child:KeyedSubtree(key:ValueKey(roomId!+"_"+(room?["status"]??"loading").toString()),child:roomPage()));
    return Scaffold(body:RefreshIndicator(onRefresh:loadRooms,child:ListView(padding:const EdgeInsets.all(16),children:[
      Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF17113D),Color(0xFF442B87),Color(0xFF147D83)]),borderRadius:BorderRadius.circular(26),boxShadow:[BoxShadow(color:const Color(0xFF33236F).withOpacity(.24),blurRadius:22,offset:const Offset(0,10))]),child:Stack(children:[
        Positioned(right:-8,top:-12,child:Icon(Icons.sports_esports_rounded,size:112,color:Colors.white.withOpacity(.08))),
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[const Icon(Icons.bolt_rounded,color:Color(0xFFFFD166),size:18),const SizedBox(width:6),const Text('MARAWIS MULTIPLAYER ARENA',style:TextStyle(color:Colors.white70,fontWeight:FontWeight.w900,fontSize:10,letterSpacing:1.3))]),
          const SizedBox(height:15),const Text('LET THE\nGAME BEGIN!',style:TextStyle(color:Colors.white,fontSize:31,height:1.0,fontWeight:FontWeight.w900,letterSpacing:-.5)),
          const SizedBox(height:10),Text(staff?'Buat arena, undang teman, dan mulai tantangannya.':'Masuk ke arena dan main bareng satu tim.',style:const TextStyle(color:Colors.white70,fontSize:13)),
          if(!staff)Padding(padding:const EdgeInsets.only(top:15),child:FilledButton.icon(onPressed:joinCode,icon:const Icon(Icons.key_rounded),label:const Text('Gabung pakai kode'),style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),padding:const EdgeInsets.symmetric(horizontal:18,vertical:13)))),
        ]),
      ])),
      const SizedBox(height:18),const Text('Pilih permainan',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900)),
      cardGame('quiz_arena','Marawis Quiz Arena','Jawab pertanyaan secara serentak.',Icons.quiz),
      cardGame('who_leader','Who Is The Leader?','Voting pemimpin tim secara real-time.',Icons.groups),
      cardGame('draw_guess','Draw & Guess','Host menggambar, anggota menebak.',Icons.brush),
      cardGame('reaction_rush','Reaction Rush','Adu refleks dan kumpulkan poin tercepat.',Icons.flash_on_rounded),
      cardGame('this_or_that','This or That','Pilih cepat dan lihat pilihan seluruh room.',Icons.thumbs_up_down_rounded),
      cardGame('word_guess','Tebak Kata','Pecahkan petunjuk sebelum waktu habis.',Icons.psychology_alt_rounded),
      cardGame('word_scramble','Susun Huruf','Acak huruf jadi kata yang benar.',Icons.sort_by_alpha_rounded),
      cardGame('emoji_guess','Tebak Emoji','Tebak kata dari kombinasi emoji.',Icons.emoji_emotions_rounded),
      cardGame('marawis_chess','Marawis Chess Arena','Catur klasik dengan bidak alat musik Marawis.',Icons.grid_4x4_rounded),
      cardGame('obby_arena','MARAWIS OBBY ARENA','Balapan rintangan 3D penuh di 6 map, hingga 30 pemain.',Icons.sports_esports_rounded),
      const SizedBox(height:18),Row(children:[const Expanded(child:Text('Room tersedia',style:TextStyle(fontWeight:FontWeight.w900,fontSize:17))),IconButton(onPressed:loadRooms,icon:const Icon(Icons.refresh))]),
      if(rooms.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('Belum ada room yang menunggu pemain.',textAlign:TextAlign.center)) else for(final r in rooms)Card(color:Colors.white,child:ListTile(title:Text(title(r['game_type'].toString())),subtitle:Text('Kode '+r['room_code'].toString()+' • Maks. '+r['max_players'].toString()+' pemain'),trailing:FilledButton(onPressed:()=>enter(r),child:const Text('Gabung')))),
      const SizedBox(height:12),OutlinedButton.icon(onPressed:()=>showModalBottomSheet(context:context,isScrollControlled:true,builder:(_)=>SizedBox(height:500,child:widget.soloGame)),icon:const Icon(Icons.person),label:const Text('Mainkan tantangan solo')),
    ])));
  }
  Widget roomPage(){
    final r=room;
    if(r==null)return const Scaffold(backgroundColor:Color(0xFF111329),body:Center(child:CircularProgressIndicator(color:Color(0xFFFFD166))));
    final status=r["status"].toString();
    if(status=="playing")return gameplayPage();
    if(status=="finished")return results();
    return Scaffold(
      backgroundColor:const Color(0xFF111329),
      body:Container(
        decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF17152F),Color(0xFF28204F),Color(0xFF123C43)])),
        child:SafeArea(child:Column(children:[
          Padding(padding:const EdgeInsets.all(16),child:Row(children:[
            _roundAction(Icons.close_rounded,leave),
            const SizedBox(width:12),
            const Expanded(child:Text("GAME ROOM",style:TextStyle(color:Colors.white70,fontWeight:FontWeight.w900,letterSpacing:2))),
            _livePill("LOBBY"),
          ])),
          Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(20,12,20,24),children:[
            Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF694BDF),Color(0xFF9B54D8)]),borderRadius:BorderRadius.circular(27)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(title(r["game_type"].toString()).toUpperCase(),style:const TextStyle(color:Colors.white70,fontWeight:FontWeight.w900,fontSize:10,letterSpacing:1.5)),
              const SizedBox(height:12),
              const Text("Siap-siap\nmain bareng!",style:TextStyle(color:Colors.white,fontSize:31,height:1.05,fontWeight:FontWeight.w900)),
              const SizedBox(height:18),
              Row(children:[
                Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),decoration:BoxDecoration(color:Colors.black.withOpacity(.18),borderRadius:BorderRadius.circular(14)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  const Text("KODE ROOM",style:TextStyle(color:Colors.white70,fontSize:9,fontWeight:FontWeight.w800)),
                  Text(r["room_code"].toString(),style:const TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.w900,letterSpacing:4)),
                ])),
                const Spacer(),
                Text(players.length.toString()+"/"+r["max_players"].toString()+" pemain",style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800)),
              ]),
            ])),
            const SizedBox(height:24),
            Row(children:[const Expanded(child:Text("Pemain di arena",style:TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w900))),Text(players.length.toString()+" ONLINE",style:const TextStyle(color:Color(0xFF70E2B2),fontSize:10,fontWeight:FontWeight.w900))]),
            const SizedBox(height:12),
            for(final p in players)Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white.withOpacity(.08),borderRadius:BorderRadius.circular(17),border:Border.all(color:Colors.white.withOpacity(.1))),child:Row(children:[
              CircleAvatar(backgroundColor:p["user_id"]==r["host_id"]?const Color(0xFFFFD166):const Color(0xFF7069D9),child:Text(p["display_name"].toString().isEmpty?"?":p["display_name"].toString()[0].toUpperCase(),style:const TextStyle(color:Color(0xFF17152F),fontWeight:FontWeight.w900))),
              const SizedBox(width:12),
              Expanded(child:Text(p["display_name"].toString(),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),
              if(p["user_id"]==r["host_id"])const Text("HOST",style:TextStyle(color:Color(0xFFFFD166),fontSize:10,fontWeight:FontWeight.w900)),
            ])),
            const SizedBox(height:12),
            Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:Colors.white.withOpacity(.07),borderRadius:BorderRadius.circular(17)),child:Row(children:[
              const Icon(Icons.tips_and_updates_rounded,color:Color(0xFFFFD166)),
              const SizedBox(width:10),
              Expanded(child:Text(host?"Mulai permainan saat minimal dua pemain sudah masuk.":"Tunggu host memulai permainan. Layar game akan terbuka otomatis untuk semua pemain.",style:const TextStyle(color:Colors.white70,fontSize:12,height:1.4))),
            ])),
            const SizedBox(height:18),
            if(host)SizedBox(width:double.infinity,height:56,child:FilledButton.icon(onPressed:players.length<2?null:start,icon:const Icon(Icons.play_arrow_rounded,size:25),label:const Text("MULAI PERMAINAN",style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:1)),style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(17))))),
            if(!host)const Center(child:Text("HOST SEDANG MENYIAPKAN GAME...",style:TextStyle(color:Colors.white54,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2))),
          ])),
        ])),
      ),
    );
  }
  Widget _roundAction(IconData icon,VoidCallback action)=>Material(color:Colors.white.withOpacity(.1),shape:const CircleBorder(),child:InkWell(customBorder:const CircleBorder(),onTap:action,child:SizedBox(width:42,height:42,child:Icon(icon,color:Colors.white,size:20))));
  Widget _livePill(String label)=>Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:7),decoration:BoxDecoration(color:const Color(0xFF70E2B2).withOpacity(.14),borderRadius:BorderRadius.circular(30),border:Border.all(color:const Color(0xFF70E2B2).withOpacity(.35))),child:Row(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.circle,size:7,color:Color(0xFF70E2B2)),const SizedBox(width:6),Text(label,style:const TextStyle(color:Color(0xFF70E2B2),fontSize:9,fontWeight:FontWeight.w900,letterSpacing:1))]));
  Widget gameplayPage(){
    final r=room!;
    return Scaffold(backgroundColor:const Color(0xFF111329),body:Stack(children:[
      Container(
        decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF17152F),Color(0xFF211D45),Color(0xFF123C43)])),
        child:SafeArea(child:Column(children:[
          Padding(padding:const EdgeInsets.fromLTRB(14,10,14,12),child:Row(children:[
            _roundAction(Icons.close_rounded,leave),
            const SizedBox(width:10),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(title(r["game_type"].toString()),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:14)),
              Text("ROOM "+r["room_code"].toString(),style:const TextStyle(color:Colors.white54,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:1.3)),
            ])),
            _livePill("LIVE"),
            const SizedBox(width:8),
            Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:8),decoration:BoxDecoration(color:Colors.white.withOpacity(.1),borderRadius:BorderRadius.circular(30)),child:Row(children:[const Icon(Icons.people_alt_rounded,color:Colors.white70,size:15),const SizedBox(width:5),Text(players.length.toString(),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900))])),
          ])),
          Expanded(child:AnimatedSwitcher(duration:const Duration(milliseconds:420),child:KeyedSubtree(key:ValueKey(state["phase"].toString()+"_"+(state["round"]??0).toString()),child:gamePanel()))),
          _playerStrip(),
        ])),
      ),
      if(showGameIntro)Positioned.fill(child:IgnorePointer(child:AnimatedOpacity(
        opacity:showGameIntro?1:0,duration:const Duration(milliseconds:250),
        child:Container(color:const Color(0xEE111329),child:Center(child:TweenAnimationBuilder<double>(
          tween:Tween<double>(begin:.72,end:1),duration:const Duration(milliseconds:650),curve:Curves.elasticOut,
          builder:(context,value,child)=>Transform.scale(scale:value,child:child),
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            const Icon(Icons.bolt_rounded,color:Color(0xFFFFD166),size:66),
            const SizedBox(height:12),
            const Text("GAME START!",style:TextStyle(color:Colors.white,fontSize:31,fontWeight:FontWeight.w900,letterSpacing:2)),
            const SizedBox(height:8),
            Text(title(r["game_type"].toString()).toUpperCase(),style:const TextStyle(color:Colors.white70,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1.5)),
          ]),
        ))),
      ))),
    ]));
  }
  Widget _playerStrip()=>Container(height:82,padding:const EdgeInsets.fromLTRB(14,9,14,10),decoration:BoxDecoration(color:Colors.black.withOpacity(.2),border:Border(top:BorderSide(color:Colors.white.withOpacity(.08)))),child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:players.length,separatorBuilder:(_,__)=>const SizedBox(width:12),itemBuilder:(context,index){
    final p=players[index];final name=p["display_name"].toString();final isMe=p["user_id"]==db.auth.currentUser?.id;
    return SizedBox(width:62,child:Column(children:[
      CircleAvatar(radius:21,backgroundColor:isMe?const Color(0xFFFFD166):const Color(0xFF7069D9),child:Text(name.isEmpty?"?":name[0].toUpperCase(),style:const TextStyle(color:Color(0xFF17152F),fontWeight:FontWeight.w900))),
      const SizedBox(height:5),
      Text(name,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:isMe?const Color(0xFFFFD166):Colors.white70,fontSize:9,fontWeight:FontWeight.w800)),
      Text(score(p["user_id"].toString()).toString()+" PTS",style:const TextStyle(color:Colors.white38,fontSize:8,fontWeight:FontWeight.w700)),
    ]));
  }));
  Widget gamePanel(){
    if(room!['game_type']=='marawis_chess')return chessPanel();
    if(room!['game_type']=='obby_arena')return ObbyArenaPanel(roomId:roomId!,userId:db.auth.currentUser!.id,players:players,startedAt:state['started_at']?.toString(),mapId:state['map_id']?.toString()??'neon_city',isHost:host,onFinish:finish);
    final key=room!['game_type'].toString();
    if(key=='quiz_arena')return quizPanel();
    if(key=='who_leader')return leaderPanel();
    if(key=='reaction_rush')return reactionPanel();
    if(key=='this_or_that')return thisOrThatPanel();
    if(key=='word_guess'||key=='word_scramble'||key=='emoji_guess')return wordPanel(key);
    return drawPanel();
  }
  Widget quizPanel(){
    final i=(state["round"] as num?)?.toInt()??0;
    final order=state["question_order"] is List?List<int>.from(state["question_order"] as List):List<int>.generate(questions.length,(n)=>n);
    if(i>=order.length)return results();
    final qIndex=order[i];final q=questions[qIndex];
    final answerOrders=state["answer_orders"] is List?state["answer_orders"] as List:[];
    final answerOrder=i<answerOrders.length?List<int>.from(answerOrders[i] as List):[0,1,2,3];
    final uid=db.auth.currentUser!.id;
    final mine=events.any((e)=>e["actor_id"]==uid&&e["event_type"]=="answer"&&e["payload"]["round"]==i);
    final count=events.where((e)=>e["event_type"]=="answer"&&e["payload"]["round"]==i).length;
    return SingleChildScrollView(padding:const EdgeInsets.fromLTRB(18,8,18,20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Text("ROUND "+(i+1).toString().padLeft(2,"0"),style:const TextStyle(color:Color(0xFFFFD166),fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1.5)),const Spacer(),Text((i+1).toString()+"/"+order.length.toString(),style:const TextStyle(color:Colors.white70,fontWeight:FontWeight.w900))]),
      const SizedBox(height:10),
      ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(value:(i+1)/order.length,minHeight:7,backgroundColor:Colors.white12,color:const Color(0xFFFFD166))),
      const SizedBox(height:22),
      Container(width:double.infinity,padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF7256D9),Color(0xFF453E9A)]),borderRadius:BorderRadius.circular(26),boxShadow:[BoxShadow(color:const Color(0xFF6D54D8).withOpacity(.2),blurRadius:24,offset:const Offset(0,10))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Icon(Icons.bolt_rounded,color:Color(0xFFFFD166),size:17),const SizedBox(width:6),Text((q["category"]??"MARAWIS CHALLENGE").toString().toUpperCase(),style:const TextStyle(color:Colors.white70,fontSize:9,fontWeight:FontWeight.w900,letterSpacing:1.2))]),
        const SizedBox(height:18),
        Text(q["q"].toString(),style:const TextStyle(color:Colors.white,fontSize:23,height:1.25,fontWeight:FontWeight.w900)),
        const SizedBox(height:15),
        Row(children:[const Icon(Icons.people_alt_rounded,color:Colors.white60,size:16),const SizedBox(width:6),Text(count.toString()+" dari "+players.length.toString()+" pemain sudah menjawab",style:const TextStyle(color:Colors.white70,fontSize:11,fontWeight:FontWeight.w700))]),
      ])),
      const SizedBox(height:20),
      const Text("PILIH JAWABANMU",style:TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.4)),
      const SizedBox(height:10),
      for(var n=0;n<answerOrder.length;n++)Padding(padding:const EdgeInsets.only(bottom:10),child:Material(color:Colors.transparent,borderRadius:BorderRadius.circular(17),child:InkWell(
        onTap:mine?null:()=>emit("answer",{"round":i,"choice":n}),
        borderRadius:BorderRadius.circular(17),
        child:Container(padding:const EdgeInsets.symmetric(horizontal:15,vertical:15),decoration:BoxDecoration(color:mine?Colors.white.withOpacity(.055):Colors.white.withOpacity(.11),borderRadius:BorderRadius.circular(17),border:Border.all(color:mine?Colors.white.withOpacity(.08):const Color(0xFF8B80E8).withOpacity(.55),width:1.2)),child:Row(children:[
          Container(width:34,height:34,alignment:Alignment.center,decoration:BoxDecoration(color:const Color(0xFF8174E6).withOpacity(.3),borderRadius:BorderRadius.circular(11)),child:Text(String.fromCharCode(65+n),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w900))),
          const SizedBox(width:12),Expanded(child:Text((q["a"] as List)[answerOrder[n]].toString(),style:const TextStyle(color:Colors.white,fontSize:14,fontWeight:FontWeight.w700))),
          Icon(mine?Icons.lock_outline_rounded:Icons.arrow_forward_rounded,color:Colors.white54,size:18),
        ])),
      ))),
      if(mine)Container(width:double.infinity,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF70E2B2).withOpacity(.12),borderRadius:BorderRadius.circular(15),border:Border.all(color:const Color(0xFF70E2B2).withOpacity(.25))),child:const Row(children:[Icon(Icons.check_circle_rounded,color:Color(0xFF70E2B2)),SizedBox(width:9),Expanded(child:Text("Jawaban terkirim! Tunggu host melanjutkan ronde.",style:TextStyle(color:Color(0xFFB7F4D8),fontWeight:FontWeight.w700,fontSize:12)))])),
      const SizedBox(height:18),
      if(host)SizedBox(width:double.infinity,height:52,child:FilledButton.icon(onPressed:()=>i+1<order.length?updateState({...state,"round":i+1}):finish(),icon:const Icon(Icons.skip_next_rounded),label:Text(i+1<order.length?"RONDE BERIKUTNYA":"LIHAT HASIL AKHIR"),style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))))),
      const SizedBox(height:10),scoreboard(),
    ]));
  }
  Widget leaderPanel(){
    final votes=events.where((e)=>e["event_type"]=="vote").toList();
    final uid=db.auth.currentUser!.id;final mine=votes.any((e)=>e["actor_id"]==uid);
    final tally=<String,int>{};for(final e in votes){final t=e["payload"]["target"]?.toString();if(t!=null)tally[t]=(tally[t]??0)+1;}
    final sorted=tally.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
    return SingleChildScrollView(padding:const EdgeInsets.fromLTRB(18,12,18,20),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(width:double.infinity,padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF087E8B),Color(0xFF3D72B7)]),borderRadius:BorderRadius.circular(25)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Icon(Icons.workspace_premium_rounded,color:Color(0xFFFFD166),size:34),
        const SizedBox(height:14),
        const Text("WHO IS THE\nNEXT LEADER?",style:TextStyle(color:Colors.white,fontSize:26,height:1.05,fontWeight:FontWeight.w900)),
        const SizedBox(height:8),
        const Text("Pilih teman yang paling cocok memimpin dan menjaga kekompakan tim.",style:TextStyle(color:Colors.white70,fontSize:12,height:1.45)),
        const SizedBox(height:15),
        Text(votes.length.toString()+"/"+players.length.toString()+" SUARA TERKUMPUL",style:const TextStyle(color:Color(0xFFFFD166),fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2)),
      ])),
      const SizedBox(height:20),
      const Text("PILIH SATU PEMAIN",style:TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.3)),
      const SizedBox(height:10),
      if(!mine)for(final p in players)if(p["user_id"]!=uid)Padding(padding:const EdgeInsets.only(bottom:9),child:Material(color:Colors.white.withOpacity(.09),borderRadius:BorderRadius.circular(17),child:InkWell(onTap:()=>emit("vote",{"target":p["user_id"]}),borderRadius:BorderRadius.circular(17),child:Padding(padding:const EdgeInsets.all(13),child:Row(children:[
        CircleAvatar(backgroundColor:const Color(0xFF70CFC4),child:Text(p["display_name"].toString().isEmpty?"?":p["display_name"].toString()[0].toUpperCase(),style:const TextStyle(color:Color(0xFF102D35),fontWeight:FontWeight.w900))),
        const SizedBox(width:12),Expanded(child:Text(p["display_name"].toString(),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),const Icon(Icons.how_to_vote_rounded,color:Color(0xFFFFD166)),
      ]))))),
      if(mine)Container(width:double.infinity,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF70E2B2).withOpacity(.12),borderRadius:BorderRadius.circular(15)),child:const Text("SUARAMU SUDAH TERCATAT ✓",style:TextStyle(color:Color(0xFF70E2B2),fontWeight:FontWeight.w900,fontSize:11,letterSpacing:1))),
      const SizedBox(height:18),
      const Text("HASIL SEMENTARA",style:TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.3)),
      const SizedBox(height:8),
      for(final v in sorted)Padding(padding:const EdgeInsets.only(bottom:8),child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white.withOpacity(.07),borderRadius:BorderRadius.circular(14)),child:Row(children:[Expanded(child:Text(playerName(v.key),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700))),Text(v.value.toString()+" suara",style:const TextStyle(color:Color(0xFFFFD166),fontWeight:FontWeight.w900))]))),
      if(host)Padding(padding:const EdgeInsets.only(top:12),child:SizedBox(width:double.infinity,height:52,child:FilledButton(onPressed:finish,style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),child:const Text("TUTUP VOTING & LIHAT HASIL")))),
    ]));
  }
  Widget drawPanel(){
    final uid=db.auth.currentUser!.id;final drawer=state["drawer_id"]?.toString();final canDraw=uid==drawer;
    final drawEvents=events.where((e)=>["draw","undo","clear"].contains(e["event_type"])).toList()..sort((a,b)=>(a['id'] as num).compareTo(b['id'] as num));
    final guesses=events.where((e)=>e["event_type"]=="guess"&&e["payload"]["accepted"]!=true).toList();
    const palette=[Color(0xFF167D68),Color(0xFF252525),Color(0xFFE64B4B),Color(0xFF3678E8),Color(0xFFFFB52E),Color(0xFF9856D8),Color(0xFFFF70A6),Color(0xFF8B5A2B)];
    return SingleChildScrollView(padding:const EdgeInsets.fromLTRB(14,8,14,18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(width:double.infinity,padding:const EdgeInsets.all(17),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFFE46C32),Color(0xFFB64F80)]),borderRadius:BorderRadius.circular(22)),child:Column(children:[
        Row(children:[const Icon(Icons.draw_rounded,color:Colors.white,size:34),const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text("DRAW & GUESS",style:TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w900)),Text(canDraw?"Giliranmu menggambar!":"Tebak gambar untuk mengambil giliran berikutnya.",style:const TextStyle(color:Colors.white70,fontSize:11))])),Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:8),decoration:BoxDecoration(color:Colors.black.withOpacity(.18),borderRadius:BorderRadius.circular(12)),child:Column(children:[const Text('SISA WAKTU',style:TextStyle(color:Colors.white70,fontSize:8,fontWeight:FontWeight.w900)),Text(_formatClock(_drawSecondsLeft),style:TextStyle(color:_drawSecondsLeft<60?const Color(0xFFFF8A80):Colors.white,fontSize:17,fontWeight:FontWeight.w900))]))]),
        const SizedBox(height:8),Align(alignment:Alignment.centerLeft,child:Text('GILIRAN: '+playerName(drawer??''),style:const TextStyle(color:Color(0xFFFFD166),fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.1))),
      ])),
      const SizedBox(height:12),
      if(canDraw)Container(width:double.infinity,padding:const EdgeInsets.symmetric(horizontal:14,vertical:12),decoration:BoxDecoration(color:const Color(0xFFFFD166).withOpacity(.13),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0xFFFFD166).withOpacity(.3))),child:Row(children:[const Icon(Icons.lightbulb_rounded,color:Color(0xFFFFD166),size:20),const SizedBox(width:8),Expanded(child:Text("KATA RAHASIA  •  "+(secretWord??"MARAWIS"),style:const TextStyle(color:Color(0xFFFFD166),fontWeight:FontWeight.w900,letterSpacing:1)))])),
      if(!canDraw)const Padding(padding:EdgeInsets.only(bottom:8),child:Text("GAMBAR RAHASIA",style:TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2))),
      const SizedBox(height:9),
      if(canDraw)Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:Colors.white.withOpacity(.08),borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Text("WARNA",style:TextStyle(color:Colors.white70,fontSize:9,fontWeight:FontWeight.w900,letterSpacing:1)),const Spacer(),Text(eraser?"PENGHAPUS":"KUAS "+brushSize.toStringAsFixed(0),style:const TextStyle(color:Colors.white70,fontSize:9,fontWeight:FontWeight.w800))]),
        const SizedBox(height:8),
        Wrap(spacing:9,runSpacing:8,children:[
          for(final color in palette)GestureDetector(onTap:()=>setState((){brushColor=color;eraser=false;}),child:Container(width:35,height:35,decoration:BoxDecoration(color:color,shape:BoxShape.circle,border:Border.all(color:brushColor==color&&!eraser?Colors.white:Colors.white30,width:brushColor==color&&!eraser?3:1)))),
          GestureDetector(onTap:()=>setState(()=>eraser=!eraser),child:Container(width:34,height:27,decoration:BoxDecoration(color:eraser?const Color(0xFFFFD166):Colors.white12,borderRadius:BorderRadius.circular(8)),child:Icon(Icons.auto_fix_high_rounded,color:eraser?const Color(0xFF241B43):Colors.white,size:17))),
          GestureDetector(onTap:()=>setState(()=>brushSize=(brushSize+2).clamp(2,24)),child:Container(width:34,height:27,decoration:BoxDecoration(color:Colors.white12,borderRadius:BorderRadius.circular(8)),child:const Icon(Icons.add_rounded,color:Colors.white,size:17))),
          GestureDetector(onTap:()=>setState(()=>brushSize=(brushSize-2).clamp(2,24)),child:Container(width:34,height:27,decoration:BoxDecoration(color:Colors.white12,borderRadius:BorderRadius.circular(8)),child:const Icon(Icons.remove_rounded,color:Colors.white,size:17))),
        ]),
        const SizedBox(height:7),
        Slider(value:brushSize,min:2,max:24,divisions:11,onChanged:(v)=>setState(()=>brushSize=v),activeColor:const Color(0xFFFFD166),inactiveColor:Colors.white24),
      ])),
      const SizedBox(height:9),
      Container(height:MediaQuery.of(context).size.width>600?440:380,width:double.infinity,decoration:BoxDecoration(color:const Color(0xFFFFFCF5),borderRadius:BorderRadius.circular(23),border:Border.all(color:Colors.white.withOpacity(.3)),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.2),blurRadius:18,offset:const Offset(0,8))]),child:ClipRRect(borderRadius:BorderRadius.circular(23),child:LayoutBuilder(builder:(context,box)=>GestureDetector(
        behavior:HitTestBehavior.opaque,
        onPanStart:canDraw?(d)=>setState(()=>activeStroke=[Offset((d.localPosition.dx/box.maxWidth).clamp(0,1),(d.localPosition.dy/box.maxHeight).clamp(0,1))]):null,
        onPanUpdate:canDraw?(d)=>setState(()=>activeStroke.add(Offset((d.localPosition.dx/box.maxWidth).clamp(0,1),(d.localPosition.dy/box.maxHeight).clamp(0,1)))):null,
        onPanEnd:canDraw?(d)async{
          final pts=activeStroke.map((p)=>{"x":p.dx,"y":p.dy}).toList();
          final color=eraser?const Color(0xFFFFFCF5):brushColor;
          final width=eraser?brushSize*3:brushSize;
          setState(()=>activeStroke=[]);
          if(pts.length>1)await emit("draw",{"points":pts,"color":color.value,"width":width});
        }:null,
        child:CustomPaint(painter:_GamePainter(drawEvents,activeStroke,eraser?const Color(0xFFFFFCF5):brushColor,eraser?brushSize*3:brushSize),child:const SizedBox.expand()),
      )))),
      if(canDraw)Padding(padding:const EdgeInsets.only(top:8),child:Row(children:[
        const Expanded(child:Text("Geser jari untuk menggambar. Gunakan undo jika salah.",style:TextStyle(color:Colors.white54,fontSize:10))),
        TextButton.icon(onPressed:()async{setState(()=>activeStroke=[]);final last=drawEvents.where((e)=>e["event_type"]=="draw"&&e["actor_id"]==uid).toList();if(last.isNotEmpty)await emit("undo",{"target":last.last["id"]});},icon:const Icon(Icons.undo_rounded,size:16),label:const Text("UNDO")),
        IconButton(tooltip:"Bersihkan kanvas",onPressed:()=>emit("clear",{}),icon:const Icon(Icons.delete_sweep_rounded,color:Color(0xFFFF8A80))),
      ])),
      if(!canDraw)Padding(padding:const EdgeInsets.only(top:13),child:Row(children:[
        Expanded(child:TextField(controller:guess,onSubmitted:(v)async{if(v.trim().isNotEmpty){await emit("guess",{"text":v.trim()});guess.clear();}},style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w800),decoration:InputDecoration(contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:18),hintText:"Ketik tebakan di sini...",hintStyle:const TextStyle(color:Colors.white54,fontSize:14),filled:true,fillColor:Colors.white.withOpacity(.12),border:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:BorderSide.none)))),
        const SizedBox(width:8),
        SizedBox(height:52,width:54,child:FilledButton(onPressed:()async{final v=guess.text.trim();if(v.isNotEmpty){await emit("guess",{"text":v});guess.clear();}},style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),padding:EdgeInsets.zero,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:const Icon(Icons.send_rounded))),
      ])),
      const SizedBox(height:15),const Text("TEBAKAN PEMAIN",style:TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2)),
      const SizedBox(height:8),
      if(guesses.isEmpty)const Text("Belum ada tebakan. Jadilah yang pertama!",style:TextStyle(color:Colors.white54,fontSize:11)),
      for(final g in guesses)Container(margin:const EdgeInsets.only(bottom:7),padding:const EdgeInsets.symmetric(horizontal:12,vertical:9),decoration:BoxDecoration(color:Colors.white.withOpacity(.08),borderRadius:BorderRadius.circular(13)),child:Row(children:[
        Expanded(child:Text(playerName(g["actor_id"].toString())+": "+(g["payload"]["text"]??"").toString(),style:const TextStyle(color:Colors.white,fontSize:15,fontWeight:FontWeight.w800))),
        if(canDraw)IconButton(onPressed:()=>emit("guess",acceptedDrawGuessPayload(targetId:g["actor_id"].toString(),round:(state["round"] as num?)?.toInt()??0)),icon:const Icon(Icons.check_circle_rounded,color:Color(0xFF70E2B2))),
      ])),
      if(host)Padding(padding:const EdgeInsets.only(top:10),child:SizedBox(width:double.infinity,height:50,child:FilledButton(onPressed:finish,style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:const Text("AKHIRI PERMAINAN")))),
    ]));
  }
  Future<void> _processChessMoves(Map<String,dynamic> liveRoom,List<Map<String,dynamic>> liveEvents)async{
    if(_processingChess||!host||roomId==null)return;
    _processingChess=true;
    try{
      final gs=Map<String,dynamic>.from(liveRoom['game_state']??{});
      final last=(gs['last_chess_event_id'] as num?)?.toInt()??0;
      final game=chess_lib.Chess.fromFEN((gs['fen']??chess_lib.Chess().fen).toString());
      var lastId=last;
      var changed=false;
      var ended=false;
      final log=List<String>.from(gs['move_log']??[]);
      final ordered=liveEvents.where((e)=>e['event_type']=='chess_move'&&((e['id'] as num?)?.toInt()??0)>last).toList()..sort((a,b)=>(a['id'] as num).compareTo(b['id'] as num));
      for(final event in ordered){
        lastId=(event['id'] as num?)?.toInt()??lastId;
        final payload=Map<String,dynamic>.from(event['payload']??{});
        final actor=event['actor_id']?.toString();
        final whiteTurn=game.turn==chess_lib.Color.WHITE;
        if((whiteTurn&&actor!=gs['white_id'])||(!whiteTurn&&actor!=gs['black_id']))continue;
        final from=payload['from']?.toString()??'';
        final to=payload['to']?.toString()??'';
        if(from.length!=2||to.length!=2)continue;
        final legal=game.moves({'square':from,'verbose':true});
        final matching=legal.where((m)=>m is Map&&m['to']==to).toList();
        if(matching.isEmpty)continue;
        final san=(matching.first['san']??(from+'-'+to)).toString();
        if(!game.move({'from':from,'to':to,'promotion':payload['promotion']??'q'}))continue;
        log.add(san);
        changed=true;
        if(game.game_over){ended=true;break;}
      }
      if(changed||lastId>last){
        final next={...gs,'fen':game.fen,'last_chess_event_id':lastId,'move_log':log,'turn_started_at':DateTime.now().toUtc().toIso8601String(),'phase':ended?'finished':'playing'};
        await db.from('multiplayer_rooms').update({'game_state':next,'status':ended?'finished':'playing'}).eq('id',roomId!);
        if(ended)_timeoutHandled=true;
      }
    }catch(e){msg('Langkah catur gagal disinkronkan: '+e.toString());}
    finally{_processingChess=false;}
  }
  String _chessPieceLabel(chess_lib.Piece? piece){
    if(piece==null)return '';
    final type=piece.type.toString().toLowerCase();
    if(type.contains('king'))return 'BEDUG';
    if(type.contains('queen'))return 'REBANA';
    if(type.contains('rook'))return 'DARBUKA';
    if(type.contains('knight'))return 'MARAWIS';
    if(type.contains('bishop'))return 'KECREK';
    return 'MINI';
  }
  Future<void> _tapChessSquare(String square)async{
    if(room==null||room!['status']!='playing')return;
    final uid=db.auth.currentUser!.id;
    final gs=state;
    final game=chess_lib.Chess.fromFEN((gs['fen']??chess_lib.Chess().fen).toString());
    final myWhite=uid==gs['white_id'];
    final myBlack=uid==gs['black_id'];
    if((game.turn==chess_lib.Color.WHITE&&!myWhite)||(game.turn==chess_lib.Color.BLACK&&!myBlack))return;
    final selected=_selectedChessSquare;
    final piece=game.get(square);
    if(selected==null){
      if(piece!=null&&((piece.color==chess_lib.Color.WHITE&&myWhite)||(piece.color==chess_lib.Color.BLACK&&myBlack)))setState(()=>_selectedChessSquare=square);
      return;
    }
    final legal=game.moves({'square':selected,'verbose':true});
    final target=legal.where((m)=>m is Map&&m['to']==square).toList();
    if(target.isNotEmpty){
      setState(()=>_selectedChessSquare=null);
      await emit('chess_move',{'from':selected,'to':square,'promotion':'q'});
      return;
    }
    if(piece!=null&&((piece.color==chess_lib.Color.WHITE&&myWhite)||(piece.color==chess_lib.Color.BLACK&&myBlack)))setState(()=>_selectedChessSquare=square);
    else setState(()=>_selectedChessSquare=null);
  }
  Widget chessPanel(){
    final gs=state;
    final uid=db.auth.currentUser!.id;
    final game=chess_lib.Chess.fromFEN((gs['fen']??chess_lib.Chess().fen).toString());
    final whiteId=gs['white_id']?.toString()??'';
    final blackId=gs['black_id']?.toString()??'';
    final myWhite=uid==whiteId;
    final myBlack=uid==blackId;
    final myTurn=(game.turn==chess_lib.Color.WHITE&&myWhite)||(game.turn==chess_lib.Color.BLACK&&myBlack);
    final whiteTurn=game.turn==chess_lib.Color.WHITE;
    final selected=_selectedChessSquare;
    final selectedMoves=selected==null?<String>{}:game.moves({'square':selected,'verbose':true}).map((m)=>(m as Map)['to'].toString()).toSet();
    final log=List<String>.from(gs['move_log']??[]);
    final seconds=_chessSecondsLeft;
    final side=whiteTurn?'PUTIH • TIM BEDUG':'HITAM • TIM REBANA';
    final activeName=whiteTurn?playerName(whiteId):playerName(blackId);
    return SingleChildScrollView(padding:const EdgeInsets.fromLTRB(14,12,14,24),child:Column(children:[
      Container(width:double.infinity,padding:const EdgeInsets.all(16),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF17113D),Color(0xFF086D70)]),borderRadius:BorderRadius.circular(22)),child:Column(children:[
        Row(children:[const Icon(Icons.music_note_rounded,color:Color(0xFFFFD166),size:22),const SizedBox(width:8),const Expanded(child:Text('MARAWIS CHESS ARENA',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900,fontSize:14,letterSpacing:1))),Text(_formatClock(seconds),style:TextStyle(color:seconds<=30?const Color(0xFFFF8A80):const Color(0xFFFFD166),fontWeight:FontWeight.w900,fontSize:19))]),
        const SizedBox(height:13),Row(children:[
          Expanded(child:_chessPlayerChip('BEDUG • PUTIH',playerName(whiteId),myWhite,const Color(0xFFFFD166))),
          const SizedBox(width:8),Expanded(child:_chessPlayerChip('REBANA • HITAM',playerName(blackId),myBlack,const Color(0xFF77D8CE))),
        ]),
        const SizedBox(height:12),Container(width:double.infinity,padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:Colors.white.withOpacity(.1),borderRadius:BorderRadius.circular(12)),child:Row(children:[Icon(Icons.circle,size:10,color:whiteTurn?const Color(0xFFFFD166):const Color(0xFF77D8CE)),const SizedBox(width:8),Expanded(child:Text(side+' • '+activeName,style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w900))),if(game.king_attacked(game.turn))const Text('SKAK!',style:TextStyle(color:Color(0xFFFF8A80),fontWeight:FontWeight.w900))])),
      ])),
      const SizedBox(height:14),
      AspectRatio(aspectRatio:1,child:Container(padding:const EdgeInsets.all(5),decoration:BoxDecoration(color:const Color(0xFF30234C),borderRadius:BorderRadius.circular(15),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.25),blurRadius:16,offset:const Offset(0,7))]),child:GridView.builder(physics:const NeverScrollableScrollPhysics(),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:8),itemCount:64,itemBuilder:(context,index){
        final row=index~/8;
        final col=index%8;
        final boardRow=myBlack?7-row:row;
        final boardCol=myBlack?7-col:col;
        final square='abcdefgh'[boardCol]+(8-boardRow).toString();
        final piece=game.get(square);
        final light=(boardRow+boardCol).isEven;
        final isSelected=selected==square;
        final isTarget=selectedMoves.contains(square);
        final isWhitePiece=piece?.color==chess_lib.Color.WHITE;
        final pieceColor=piece==null?Colors.transparent:(isWhitePiece?const Color(0xFFFFE7A5):const Color(0xFF75D6CB));
        final ink=piece==null?Colors.transparent:(isWhitePiece?const Color(0xFF39254E):const Color(0xFF142B39));
        return InkWell(onTap:()=>_tapChessSquare(square),child:Container(decoration:BoxDecoration(color:isSelected?const Color(0xFFFFD166):light?const Color(0xFFE8DCC4):const Color(0xFF826C91),border:Border.all(color:Colors.black.withOpacity(.07),width:.4)),child:Stack(alignment:Alignment.center,children:[
          if(isTarget)Container(width:piece==null?12:30,height:piece==null?12:30,decoration:BoxDecoration(color:const Color(0xFF30C69A).withOpacity(piece==null ? 0.65 : 0.22),shape:BoxShape.circle,border:piece==null?null:Border.all(color:const Color(0xFF30C69A),width:2))),
          if(piece!=null)Column(mainAxisAlignment:MainAxisAlignment.center,children:[
            Container(width:MediaQuery.of(context).size.width/11,height:MediaQuery.of(context).size.width/11,constraints:const BoxConstraints(maxWidth:43,maxHeight:43,minWidth:20,minHeight:20),decoration:BoxDecoration(color:pieceColor,shape:BoxShape.circle,border:Border.all(color:ink.withOpacity(.45),width:1.4),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.18),blurRadius:3,offset:const Offset(0,2))]),child:CustomPaint(painter:_MarawisPiecePainter(piece.type.toString().toLowerCase(),isWhitePiece),size:Size.infinite)),
            if(MediaQuery.of(context).size.width>390)Text(_chessPieceLabel(piece),maxLines:1,overflow:TextOverflow.clip,style:TextStyle(color:ink,fontSize:6,fontWeight:FontWeight.w900)),
          ]),
          if(col==0)Positioned(left:2,top:1,child:Text((8-boardRow).toString(),style:TextStyle(fontSize:8,color:light?const Color(0xFF6B5876):Colors.white70,fontWeight:FontWeight.w900))),
          if(row==7)Positioned(right:2,bottom:0,child:Text('abcdefgh'[boardCol],style:TextStyle(fontSize:8,color:light?const Color(0xFF6B5876):Colors.white70,fontWeight:FontWeight.w900))),
        ])));
      }))),
      const SizedBox(height:12),
      Text(myTurn?'GILIRAN KAMU • Pilih bidak lalu kotak tujuan':'Menunggu lawan menyelesaikan langkah...',style:TextStyle(color:myTurn?const Color(0xFFFFD166):Colors.white70,fontSize:12,fontWeight:FontWeight.w800),textAlign:TextAlign.center),
      const SizedBox(height:14),
      Container(width:double.infinity,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white.withOpacity(.07),borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('RIWAYAT LANGKAH',style:TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1)),
        const SizedBox(height:8),if(log.isEmpty)const Text('Langkah pertama menanti...',style:TextStyle(color:Colors.white54,fontSize:12)),
        Wrap(spacing:8,runSpacing:6,children:[for(var i=0;i<log.length;i++)Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),decoration:BoxDecoration(color:Colors.white.withOpacity(.09),borderRadius:BorderRadius.circular(8)),child:Text((i+1).toString()+'. '+log[i],style:const TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w700)))]),
      ])),
      if(game.game_over)Padding(padding:const EdgeInsets.only(top:12),child:Text(game.moves().isEmpty&&game.king_attacked(game.turn)?'SKAKMAT! Pertandingan selesai.':'Pertandingan selesai • remis.',style:const TextStyle(color:Color(0xFFFFD166),fontWeight:FontWeight.w900,fontSize:16))),
      if(host)Padding(padding:const EdgeInsets.only(top:12),child:TextButton(onPressed:finish,child:const Text('AKHIRI PERTANDINGAN'))),
    ]));
  }
  Widget _chessPlayerChip(String title,String name,bool mine,Color accent)=>Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:accent.withOpacity(.13),borderRadius:BorderRadius.circular(13),border:Border.all(color:accent.withOpacity(.45))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:TextStyle(color:accent,fontSize:9,fontWeight:FontWeight.w900)),const SizedBox(height:4),Text(name+(mine?' • KAMU':''),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w800))]));
  Widget wordPanel(String type){
    final round=(state['round'] as num?)?.toInt()??0;
    final answers=events.where((e)=>e['event_type']=='word_answer'&&e['payload']['round']==round).toList();
    final seconds=_wordSecondsLeft;
    final prompt=type=='word_guess'?(state['clue']??'').toString():type=='word_scramble'?(state['scrambled']??'').toString().split('').join('  '):(state['emoji']??'').toString();
    final heading=type=='word_guess'?'TEBAK KATA':type=='word_scramble'?'SUSUN HURUF':'TEBAK EMOJI';
    return SingleChildScrollView(padding:const EdgeInsets.fromLTRB(18,12,18,20),child:Column(children:[
      Container(width:double.infinity,padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF43258F),Color(0xFF087E83)]),borderRadius:BorderRadius.circular(25)),child:Column(children:[
        Row(children:[Expanded(child:Text(heading,style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w900,letterSpacing:1))),Container(padding:const EdgeInsets.symmetric(horizontal:13,vertical:9),decoration:BoxDecoration(color:Colors.black.withOpacity(.2),borderRadius:BorderRadius.circular(13)),child:Column(children:[const Text('WAKTU',style:TextStyle(color:Colors.white70,fontSize:9,fontWeight:FontWeight.w900)),Text(_formatClock(seconds),style:TextStyle(color:seconds<=10?const Color(0xFFFF8A80):const Color(0xFFFFD166),fontSize:22,fontWeight:FontWeight.w900))]))]),
        const SizedBox(height:18),Text('RONDE ROUND_PLACEHOLDER / 10'.replaceAll('ROUND_PLACEHOLDER',(round+1).toString()),style:const TextStyle(color:Colors.white70,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1.5)),
        const SizedBox(height:18),Container(width:double.infinity,padding:const EdgeInsets.symmetric(horizontal:15,vertical:24),decoration:BoxDecoration(color:Colors.white.withOpacity(.12),borderRadius:BorderRadius.circular(18)),child:Text(prompt,textAlign:TextAlign.center,style:TextStyle(color:Colors.white,fontSize:type=='word_scramble'?29:type=='emoji_guess'?47:20,fontWeight:FontWeight.w900,height:1.35,letterSpacing:type=='word_scramble'?4:0))),
        const SizedBox(height:12),Text(type=='word_guess'?'Baca petunjuk lalu tebak katanya.':type=='word_scramble'?'Susun huruf acak menjadi kata yang benar.':'Tebak kata dari kombinasi emoji.',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70,fontSize:12)),
      ])),
      const SizedBox(height:18),
      Row(children:[
        Expanded(child:TextField(controller:guess,onSubmitted:(v)=>_submitWordAnswer(v,round),textCapitalization:TextCapitalization.characters,style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w800),decoration:InputDecoration(hintText:'Tulis jawabanmu...',hintStyle:const TextStyle(color:Colors.white54,fontSize:14),filled:true,fillColor:Colors.white.withOpacity(.1),contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:17),border:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:BorderSide.none)))),
        const SizedBox(width:8),SizedBox(height:55,width:58,child:FilledButton(onPressed:()=>_submitWordAnswer(guess.text,round),style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),padding:EdgeInsets.zero,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15))),child:const Icon(Icons.send_rounded,size:23))),
      ]),
      const SizedBox(height:18),Align(alignment:Alignment.centerLeft,child:Text('JAWABAN PEMAIN  ${answers.length}/${players.length}',style:const TextStyle(color:Colors.white70,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1))),
      const SizedBox(height:8),
      for(final e in answers)Container(width:double.infinity,margin:const EdgeInsets.only(bottom:7),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white.withOpacity(.08),borderRadius:BorderRadius.circular(13)),child:Row(children:[Expanded(child:Text(playerName(e['actor_id'].toString()),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),Text((e['payload']['text']??'').toString(),style:const TextStyle(color:Color(0xFFFFD166),fontWeight:FontWeight.w900))])),
      scoreboard(),
    ]));
  }
  Future<void> _submitWordAnswer(String value,int round)async{final text=value.trim();if(text.isEmpty)return;guess.clear();final normalized=text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'),'');final answer=(state['answer']??'').toString().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'),'');await emit('word_answer',{'round':round,'text':text,'correct':normalized==answer});}
  Widget reactionPanel(){
    final round=(state["round"] as num?)?.toInt()??0;
    final open=state["tap_open"]==true;
    final uid=db.auth.currentUser!.id;
    final taps=events.where((e)=>e["event_type"]=="reaction_tap"&&e["payload"]["round"]==round).toList()
      ..sort((a,b)=>DateTime.tryParse(a["created_at"].toString())?.compareTo(DateTime.tryParse(b["created_at"].toString())??DateTime.now())??0);
    final mine=taps.any((e)=>e["actor_id"]==uid);
    return SingleChildScrollView(
      padding:const EdgeInsets.fromLTRB(18,12,18,20),
      child:Column(children:[
        Container(
          width:double.infinity,padding:const EdgeInsets.all(22),
          decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF4524A8),Color(0xFFE04F91)]),borderRadius:BorderRadius.circular(25)),
          child:Column(children:[
            const Icon(Icons.bolt_rounded,color:Color(0xFFFFD166),size:48),
            const SizedBox(height:9),
            const Text("REACTION RUSH",style:TextStyle(color:Colors.white,fontSize:24,fontWeight:FontWeight.w900,letterSpacing:1)),
            const SizedBox(height:7),
            Text("RONDE ${round+1} / 3",style:const TextStyle(color:Colors.white70,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1.5)),
            const SizedBox(height:15),
            Text(open?"TEKAN SECEPAT MUNGKIN!":"TUNGGU ABA-ABA HOST",style:const TextStyle(color:Color(0xFFFFD166),fontSize:13,fontWeight:FontWeight.w900)),
          ]),
        ),
        const SizedBox(height:20),
        if(open)
          SizedBox(
            width:220,height:220,
            child:Material(
              color:mine?const Color(0xFF70E2B2):const Color(0xFFFFD166),
              shape:const CircleBorder(),elevation:8,
              child:InkWell(
                customBorder:const CircleBorder(),
                onTap:mine?null:()=>emit("reaction_tap",{"round":round}),
                child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
                  Icon(mine?Icons.check_rounded:Icons.touch_app_rounded,color:const Color(0xFF211744),size:56),
                  const SizedBox(height:8),
                  Text(mine?"TERKIRIM!":"TAP!",style:const TextStyle(color:Color(0xFF211744),fontSize:25,fontWeight:FontWeight.w900)),
                ])),
              ),
            ),
          )
        else
          const Padding(padding:EdgeInsets.symmetric(vertical:45),child:Icon(Icons.hourglass_top_rounded,color:Colors.white54,size:60)),
        const SizedBox(height:20),
        const Text("URUTAN PEMAIN",style:TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.3)),
        const SizedBox(height:9),
        for(var i=0;i<taps.length;i++)
          Container(
            margin:const EdgeInsets.only(bottom:7),padding:const EdgeInsets.all(12),
            decoration:BoxDecoration(color:Colors.white.withOpacity(.08),borderRadius:BorderRadius.circular(14)),
            child:Row(children:[
              Text("#${i+1}",style:const TextStyle(color:Color(0xFFFFD166),fontWeight:FontWeight.w900)),
              const SizedBox(width:12),
              Expanded(child:Text(playerName(taps[i]["actor_id"].toString()),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),
              if(i==0)const Icon(Icons.emoji_events_rounded,color:Color(0xFFFFD166)),
            ]),
          ),
        if(taps.isEmpty)const Text("Belum ada yang menekan.",style:TextStyle(color:Colors.white54,fontSize:11)),
        if(host)
          Padding(
            padding:const EdgeInsets.only(top:16),
            child:SizedBox(
              width:double.infinity,height:52,
              child:FilledButton(
                onPressed:!open?()=>updateState({...state,"tap_open":true}):()=>round<2?updateState({...state,"round":round+1,"tap_open":false}):finish(),
                style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
                child:Text(!open?"BUKA ABA-ABA":round<2?"RONDE BERIKUTNYA":"SELESAI"),
              ),
            ),
          ),
      ]),
    );
  }
  Widget thisOrThatPanel(){
    const prompts=[
      ["Latihan pagi","Latihan sore"],
      ["Tampil di panggung besar","Tampil di acara sekolah"],
      ["Rebana","Darbuka"],
      ["Makan bersama","Nonton bersama"],
      ["Lagu cepat","Lagu bertempo santai"],
      ["Jadi pemain inti","Jadi koordinator acara"],
      ["Latihan rutin","Latihan intensif menjelang tampil"],
      ["Kerja tim","Tantangan individu"],
    ];
    final round=(state["round"] as num?)?.toInt()??0;
    if(round>=prompts.length)return results();
    final options=prompts[round];
    final uid=db.auth.currentUser!.id;
    final votes=events.where((e)=>e["event_type"]=="choice_vote"&&e["payload"]["round"]==round).toList();
    final mine=votes.any((e)=>e["actor_id"]==uid);
    final tally=[0,0];
    for(final v in votes){final n=(v["payload"]["choice"] as num?)?.toInt()??-1;if(n>=0&&n<2)tally[n]++;}
    return SingleChildScrollView(
      padding:const EdgeInsets.fromLTRB(18,12,18,20),
      child:Column(children:[
        Container(
          width:double.infinity,padding:const EdgeInsets.all(22),
          decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF087E8B),Color(0xFF5A4ACB)]),borderRadius:BorderRadius.circular(24)),
          child:Column(children:[
            const Icon(Icons.thumbs_up_down_rounded,color:Color(0xFFFFD166),size:38),
            const SizedBox(height:10),
            const Text("THIS OR THAT",style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w900,letterSpacing:1)),
            const SizedBox(height:6),
            Text("PILIHAN ${round+1} / ${prompts.length}",style:const TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.4)),
          ]),
        ),
        const SizedBox(height:22),
        for(var i=0;i<2;i++)
          Padding(
            padding:const EdgeInsets.only(bottom:12),
            child:Material(
              color:mine?Colors.white.withOpacity(.06):const Color(0xFF4C439C),
              borderRadius:BorderRadius.circular(20),
              child:InkWell(
                onTap:mine?null:()=>emit("choice_vote",{"round":round,"choice":i}),
                borderRadius:BorderRadius.circular(20),
                child:Container(
                  width:double.infinity,padding:const EdgeInsets.all(23),
                  decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFF9A8FEA).withOpacity(.4))),
                  child:Column(children:[
                    Text(i==0?"A":"B",style:const TextStyle(color:Color(0xFFFFD166),fontSize:12,fontWeight:FontWeight.w900)),
                    const SizedBox(height:7),
                    Text(options[i],textAlign:TextAlign.center,style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w900)),
                    const SizedBox(height:8),
                    Text("${tally[i]} suara",style:const TextStyle(color:Colors.white70,fontSize:11,fontWeight:FontWeight.w700)),
                  ]),
                ),
              ),
            ),
          ),
        if(mine)const Text("Pilihanmu sudah dikirim. Tunggu host.",style:TextStyle(color:Color(0xFF70E2B2),fontSize:11,fontWeight:FontWeight.w800)),
        if(host)
          Padding(
            padding:const EdgeInsets.only(top:12),
            child:SizedBox(
              width:double.infinity,height:52,
              child:FilledButton(
                onPressed:()=>round+1<prompts.length?updateState({...state,"round":round+1}):finish(),
                style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))),
                child:Text(round+1<prompts.length?"PERTANYAAN BERIKUTNYA":"LIHAT HASIL"),
              ),
            ),
          ),
        const SizedBox(height:16),
        scoreboard(),
      ]),
    );
  }
  Widget scoreboard(){
    final sorted=players.toList()..sort((a,b)=>score(b["user_id"].toString()).compareTo(score(a["user_id"].toString())));
    return Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white.withOpacity(.07),borderRadius:BorderRadius.circular(18),border:Border.all(color:Colors.white.withOpacity(.08))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Row(children:[Icon(Icons.leaderboard_rounded,color:Color(0xFFFFD166),size:17),SizedBox(width:7),Text("LIVE SCOREBOARD",style:TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2))]),
      const SizedBox(height:8),
      for(var i=0;i<sorted.length;i++)Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[
        SizedBox(width:24,child:Text((i+1).toString(),style:TextStyle(color:i==0?const Color(0xFFFFD166):Colors.white54,fontWeight:FontWeight.w900))),
        Expanded(child:Text(sorted[i]["display_name"].toString(),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:12))),
        Text(score(sorted[i]["user_id"].toString()).toString()+" PTS",style:const TextStyle(color:Color(0xFF70E2B2),fontWeight:FontWeight.w900,fontSize:11)),
      ])),
    ]));
  }
  Widget results()=>Scaffold(
    backgroundColor:const Color(0xFF111329),
    body:Container(
      decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF17152F),Color(0xFF34265F),Color(0xFF124A4B)])),
      child:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Container(width:92,height:92,decoration:BoxDecoration(color:const Color(0xFFFFD166).withOpacity(.16),shape:BoxShape.circle,border:Border.all(color:const Color(0xFFFFD166).withOpacity(.5),width:2)),child:const Icon(Icons.emoji_events_rounded,color:Color(0xFFFFD166),size:54)),
        const SizedBox(height:18),
        const Text("GAME OVER!",style:TextStyle(color:Colors.white,fontSize:31,fontWeight:FontWeight.w900,letterSpacing:1.4)),
        const SizedBox(height:7),
        Text(title(room?["game_type"].toString()??""),style:const TextStyle(color:Colors.white70,fontWeight:FontWeight.w700)),
        const SizedBox(height:24),
        scoreboard(),
        const SizedBox(height:22),
        SizedBox(width:double.infinity,height:54,child:FilledButton.icon(onPressed:leave,icon:const Icon(Icons.home_rounded),label:const Text("KEMBALI KE LOBBY"),style:FilledButton.styleFrom(backgroundColor:const Color(0xFFFFD166),foregroundColor:const Color(0xFF211744),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16))))),
      ])))),
    ),
  );
}
class _GamePainter extends CustomPainter{
  _GamePainter(this.events,this.current,this.currentColor,this.currentWidth);
  final List<Map<String,dynamic>> events;final List<Offset> current;final Color currentColor;final double currentWidth;
  void stroke(Canvas canvas,Size size,List<dynamic> raw,Color color,double width){
    if(raw.length<2)return;final pts=<Offset>[];
    for(final v in raw){if(v is! Map)continue;final x=(v['x'] as num?)?.toDouble()??0;final y=(v['y'] as num?)?.toDouble()??0;pts.add(Offset(x*size.width,y*size.height));}
    if(pts.length<2)return;final path=Path()..moveTo(pts.first.dx,pts.first.dy);
    if(pts.length==2){path.lineTo(pts.last.dx,pts.last.dy);}else{for(var i=1;i<pts.length-1;i++){final mid=Offset((pts[i].dx+pts[i+1].dx)/2,(pts[i].dy+pts[i+1].dy)/2);path.quadraticBezierTo(pts[i].dx,pts[i].dy,mid.dx,mid.dy);}path.lineTo(pts.last.dx,pts.last.dy);}
    final p=Paint()..color=color..strokeWidth=width..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round..style=PaintingStyle.stroke..isAntiAlias=true;canvas.drawPath(path,p);
  }
  @override void paint(Canvas canvas,Size size){
    final visible=<Map<String,dynamic>>[];
    for(final e in events){final type=e['event_type'];if(type=='clear'){visible.clear();}else if(type=='undo'){visible.removeWhere((v)=>v['id']==e['payload']?['target']);}else if(type=='draw'){visible.add(e);}}
    for(final e in visible){final payload=e['payload'] is Map ? e['payload'] as Map : <String,dynamic>{};final raw=payload['points'];if(raw is! List)continue;final color=Color((payload['color'] as num?)?.toInt()??const Color(0xFF167D68).value);final width=(payload['width'] as num?)?.toDouble()??5;stroke(canvas,size,raw,color,width);}
    if(current.length>1)stroke(canvas,size,current.map((p)=>{'x':p.dx,'y':p.dy}).toList(),currentColor,currentWidth);
  }
  @override bool shouldRepaint(covariant _GamePainter old)=>true;
}


class _MarawisPiecePainter extends CustomPainter{
  _MarawisPiecePainter(this.kind,this.light);
  final String kind;
  final bool light;
  @override void paint(Canvas canvas,Size size){
    final w=size.width,h=size.height;
    final ink=Paint()..color=(light?const Color(0xFF563B54):const Color(0xFF173C45))..style=PaintingStyle.fill..isAntiAlias=true;
    final trim=Paint()..color=(light?const Color(0xFFB77B37):const Color(0xFFB9F0E6))..style=PaintingStyle.stroke..strokeWidth=w*.065..isAntiAlias=true;
    final fill=Paint()..color=(light?const Color(0xFFFFD98D):const Color(0xFF4FA99E))..style=PaintingStyle.fill..isAntiAlias=true;
    final cx=w/2;
    if(kind.contains('king')){
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w*.28,h*.3,w*.44,h*.52),Radius.circular(w*.12)),fill);
      canvas.drawOval(Rect.fromLTWH(w*.25,h*.23,w*.5,h*.16),trim);
      canvas.drawLine(Offset(w*.32,h*.3),Offset(w*.68,h*.3),trim);
      final crown=Path()..moveTo(w*.3,h*.22)..lineTo(w*.34,h*.06)..lineTo(w*.48,h*.16)..lineTo(w*.62,h*.06)..lineTo(w*.7,h*.22)..close();
      canvas.drawPath(crown,ink);canvas.drawPath(crown,trim);
      canvas.drawRect(Rect.fromLTWH(w*.22,h*.82,w*.56,h*.08),ink);
    }else if(kind.contains('queen')){
      canvas.drawCircle(Offset(cx,h*.5),w*.34,fill);
      canvas.drawCircle(Offset(cx,h*.5),w*.27,trim);
      canvas.drawCircle(Offset(cx,h*.5),w*.08,ink);
      for(final a in [0.0,1.57,3.14,4.71]){final p=Offset(cx+cos(a)*w*.17,h*.5+sin(a)*w*.17);canvas.drawCircle(p,w*.045,ink);}
    }else if(kind.contains('rook')){
      final p=Path()..moveTo(w*.3,h*.2)..lineTo(w*.7,h*.2)..lineTo(w*.58,h*.76)..lineTo(w*.42,h*.76)..close();
      canvas.drawPath(p,fill);canvas.drawPath(p,trim);
      canvas.drawOval(Rect.fromLTWH(w*.27,h*.12,w*.46,h*.16),ink);canvas.drawOval(Rect.fromLTWH(w*.27,h*.12,w*.46,h*.16),trim);
      canvas.drawLine(Offset(w*.38,h*.46),Offset(w*.62,h*.46),trim);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w*.27,h*.78,w*.46,h*.1),Radius.circular(w*.04)),ink);
    }else if(kind.contains('knight')){
      for(final x in [w*.25,w*.58]){
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x,h*.27,w*.2,h*.48),Radius.circular(w*.07)),fill);
        canvas.drawOval(Rect.fromLTWH(x-w*.025,h*.2,w*.25,h*.15),trim);
        canvas.drawLine(Offset(x+w*.1,h*.35),Offset(x+w*.1,h*.68),trim);
      }
      canvas.drawLine(Offset(w*.2,h*.78),Offset(w*.82,h*.78),ink..strokeWidth=w*.07..strokeCap=StrokeCap.round);
    }else if(kind.contains('bishop')){
      canvas.drawLine(Offset(cx,h*.23),Offset(cx,h*.8),ink..strokeWidth=w*.09..strokeCap=StrokeCap.round);
      canvas.drawCircle(Offset(w*.37,h*.36),w*.19,fill);canvas.drawCircle(Offset(w*.63,h*.36),w*.19,fill);
      canvas.drawCircle(Offset(w*.37,h*.36),w*.19,trim);canvas.drawCircle(Offset(w*.63,h*.36),w*.19,trim);
      canvas.drawCircle(Offset(w*.37,h*.36),w*.045,ink);canvas.drawCircle(Offset(w*.63,h*.36),w*.045,ink);
      canvas.drawRect(Rect.fromLTWH(w*.24,h*.79,w*.52,h*.09),ink);
    }else{
      canvas.drawCircle(Offset(cx,h*.48),w*.3,fill);
      canvas.drawCircle(Offset(cx,h*.48),w*.23,trim);
      canvas.drawCircle(Offset(cx,h*.48),w*.07,ink);
      canvas.drawRect(Rect.fromLTWH(w*.28,h*.79,w*.44,h*.09),ink);
    }
  }
  @override bool shouldRepaint(covariant _MarawisPiecePainter old)=>old.kind!=kind||old.light!=light;
}
