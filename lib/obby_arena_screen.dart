import 'dart:async';
import 'dart:html' as html;
import 'dart:math' as math;
import 'dart:ui_web' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ObbyArenaPanel extends StatefulWidget {
  const ObbyArenaPanel({super.key,required this.roomId,required this.userId,required this.players,required this.isHost,required this.onFinish,required this.mapId,this.startedAt});
  final String roomId,userId,mapId;
  final List<Map<String,dynamic>> players;
  final bool isHost;
  final Future<void> Function() onFinish;
  final String? startedAt;
  @override State<ObbyArenaPanel> createState()=>_ObbyArenaPanelState();
}
class _ObbyArenaPanelState extends State<ObbyArenaPanel>{
  static int sequence=0;
  static const maps=<Map<String,String>>[
    {'id':'neon_city','name':'NEON CITY','detail':'Kota futuristik penuh cahaya neon','emoji':'🌃'},
    {'id':'jungle_ruins','name':'JUNGLE RUINS','detail':'Kuil kuno di tengah hutan','emoji':'🌴'},
    {'id':'candy_canyon','name':'CANDY CANYON','detail':'Lintasan warna-warni di lembah permen','emoji':'🍬'},
    {'id':'sky_islands','name':'SKY ISLANDS','detail':'Pulau terapung di atas awan','emoji':'☁️'},
    {'id':'lava_core','name':'LAVA CORE','detail':'Arena vulkanik bercahaya','emoji':'🌋'},
    {'id':'ice_kingdom','name':'ICE KINGDOM','detail':'Kerajaan es dan kristal','emoji':'❄️'},
  ];
  static const layouts=<String,List<List<Object>>>{
    'neon_city':[[.12,1,'BLOCK'],[.24,0,'GATE'],[.36,2,'BAR'],[.49,1,'BLOCK'],[.62,0,'GATE'],[.75,2,'BAR'],[.88,1,'BLOCK']],
    'jungle_ruins':[[.11,0,'BLOCK'],[.22,2,'GATE'],[.34,1,'BAR'],[.47,0,'BLOCK'],[.59,2,'GATE'],[.72,1,'BAR'],[.85,0,'BLOCK']],
    'candy_canyon':[[.10,2,'GATE'],[.23,1,'BLOCK'],[.37,0,'BAR'],[.50,2,'BLOCK'],[.63,1,'GATE'],[.77,0,'BAR'],[.90,2,'BLOCK']],
    'sky_islands':[[.12,1,'BAR'],[.25,2,'BLOCK'],[.38,0,'GATE'],[.51,1,'BAR'],[.64,2,'BLOCK'],[.77,0,'GATE'],[.89,1,'BAR']],
    'lava_core':[[.10,0,'BLOCK'],[.22,1,'GATE'],[.35,2,'BAR'],[.48,0,'BLOCK'],[.61,1,'GATE'],[.74,2,'BAR'],[.88,0,'BLOCK']],
    'ice_kingdom':[[.11,2,'BLOCK'],[.24,0,'BAR'],[.37,1,'GATE'],[.50,2,'BLOCK'],[.63,0,'BAR'],[.76,1,'GATE'],[.89,2,'BLOCK']],
  };
  final db=Supabase.instance.client;
  Timer? motion;
  StreamSubscription<html.MessageEvent>? messageSub;
  html.IFrameElement? frame;
  late final String viewType;
  DateTime? jumpUntil;
  DateTime lastSync=DateTime.fromMillisecondsSinceEpoch(0),lastScene=DateTime.fromMillisecondsSinceEpoch(0);
  double progress=0,checkpoint=0;
  int lane=1;
  bool finished=false,syncing=false;
  final Set<int> cleared={};
  String get mapId=>layouts.containsKey(widget.mapId)?widget.mapId:'neon_city';
  String get mapName=>maps.firstWhere((m)=>m['id']==mapId)['name']!;
  List<List<Object>> get obstacles=>layouts[mapId]!;
  DateTime get startTime=>DateTime.tryParse(widget.startedAt??'')?.toLocal()??DateTime.now();
  int get elapsed=>DateTime.now().difference(startTime).inSeconds.clamp(0,120).toInt();
  Map<String,dynamic>? get mine{for(final p in widget.players){if(p['user_id']?.toString()==widget.userId)return p;}return null;}

  @override void initState(){
    super.initState();
    progress=(mine?['obby_progress'] as num?)?.toDouble()??0;
    lane=((mine?['obby_lane'] as num?)?.toInt()??1).clamp(0,2).toInt();
    checkpoint=(mine?['obby_checkpoint'] as num?)?.toDouble()??0;
    finished=mine?['obby_finished_at']!=null;
    lastSync=DateTime.now();
    viewType='obby-arena-3d-'+(sequence++).toString();
    ui.platformViewRegistry.registerViewFactory(viewType,(int id){
      final el=html.IFrameElement()
        ..src=Uri.base.resolve('assets/assets/obby_arena_3d.html?map='+mapId).toString()
        ..title='Marawis Obby Arena 3D'
        ..allow='fullscreen'
        ..style.border='0'
        ..style.width='100%'
        ..style.height='100%'
        ..style.display='block'
        ..style.backgroundColor='#081226';
      frame=el;
      return el;
    });
    messageSub=html.window.onMessage.listen((event){
      if(event.source!=frame?.contentWindow)return;
      if(event.data is Map&&event.data['type']=='ready')postState(init:true);
    });
    motion=Timer.periodic(const Duration(milliseconds:50),(_)=>tick());
  }
  @override void didUpdateWidget(covariant ObbyArenaPanel old){
    super.didUpdateWidget(old);
    if(old.mapId!=widget.mapId){cleared.clear();progress=0;checkpoint=0;lane=1;postState(init:true);}
    else if(old.players!=widget.players)postState();
  }
  @override void dispose(){motion?.cancel();messageSub?.cancel();super.dispose();}

  void postState({bool init=false}){
    final win=frame?.contentWindow;
    if(win==null)return;
    win.postMessage({
      'type':init?'init':'state','mapId':mapId,'userId':widget.userId,
      'progress':progress,'lane':lane,
      'jumping':jumpUntil!=null&&DateTime.now().isBefore(jumpUntil!),
      'players':widget.players.map((p)=>({
        'user_id':p['user_id']?.toString(),
        'display_name':p['display_name']?.toString()??'Pemain',
        'obby_progress':(p['obby_progress'] as num?)?.toDouble()??0,
        'obby_lane':(p['obby_lane'] as num?)?.toInt()??1,
      })).toList(),
    },'*');
  }
  void tick(){
    if(!mounted||finished)return;
    final now=DateTime.now(),jumping=jumpUntil!=null&&DateTime.now().isBefore(jumpUntil!);
    var next=(progress+.00105).clamp(0.0,1.0).toDouble();
    for(var i=0;i<obstacles.length;i++){
      final o=obstacles[i],at=(o[0] as num).toDouble(),obLane=(o[1] as num).toInt();
      if(cleared.contains(i)||next<at)continue;
      if(lane==obLane&&!jumping){
        next=math.max(checkpoint,at-.055).toDouble();lane=1;jumpUntil=null;
        message('Terhalang! Pindah jalur atau lompat. Kamu kembali ke checkpoint.');
        break;
      }
      cleared.add(i);
      if((i+1)%2==0)checkpoint=math.min(.94,at+.035).toDouble();
    }
    setState(()=>{progress=next;if(progress>=1)finished=true;});
    if(now.difference(lastScene).inMilliseconds>=100){lastScene=now;postState();}
    if(finished){motion?.cancel();syncPosition(finish:true);}
    else if(now.difference(lastSync).inMilliseconds>=700){lastSync=now;syncPosition();}
  }
  void message(String value){
    if(!mounted)return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value),duration:const Duration(milliseconds:1400),behavior:SnackBarBehavior.floating));
  }
  void move(int delta){if(finished)return;setState(()=>lane=(lane+delta).clamp(0,2).toInt());postState();}
  void jump(){if(finished)return;setState(()=>jumpUntil=DateTime.now().add(const Duration(milliseconds:950)));postState();}
  Future<void> syncPosition({bool finish=false})async{
    if(syncing)return;
    syncing=true;
    try{
      await db.from('multiplayer_players').update({
        'obby_progress':progress,'obby_lane':lane,'obby_checkpoint':checkpoint,
        'obby_finished_at':finish?DateTime.now().toUtc().toIso8601String():null,
        'score':finish?math.max(100,1000-elapsed*5):(progress*500).round(),
      }).eq('room_id',widget.roomId).eq('user_id',widget.userId);
    }catch(_){if(finish&&mounted)message('Hasil belum tersimpan. Periksa koneksi.');}
    finally{syncing=false;}
  }
  List<Map<String,dynamic>> get ranking{
    final copy=widget.players.map((p)=>Map<String,dynamic>.from(p)).toList();
    copy.sort((a,b){
      final ad=a['obby_finished_at']!=null,bd=b['obby_finished_at']!=null;
      if(ad!=bd)return ad?-1:1;
      return ((b['obby_progress'] as num?)?.toDouble()??0).compareTo((a['obby_progress'] as num?)?.toDouble()??0);
    });
    return copy;
  }

  @override Widget build(BuildContext context){
    final jumping=jumpUntil!=null&&DateTime.now().isBefore(jumpUntil!);
    final sorted=ranking;
    return SingleChildScrollView(padding:const EdgeInsets.fromLTRB(14,10,14,20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFF102C53),Color(0xFF174F66),Color(0xFF39245E)]),borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Icon(Icons.view_in_ar_rounded,color:Color(0xFFFFD166),size:21),const SizedBox(width:8),const Expanded(child:Text('MARAWIS OBBY ARENA 3D',style:TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w900,letterSpacing:.8))),pill(finished?'FINISHED':'LIVE RACE')]),
        const SizedBox(height:9),Text(mapName,style:const TextStyle(color:Color(0xFFFFD166),fontSize:22,fontWeight:FontWeight.w900)),
        const SizedBox(height:5),const Text('30 PLAYER ROOM • THIRD-PERSON 3D • WEBGL',style:TextStyle(color:Colors.white70,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:.6)),
        const SizedBox(height:14),Row(children:[
          Expanded(child:stat('PROGRESS',(progress*100).round().toString()+'%')),const SizedBox(width:8),
          Expanded(child:stat('WAKTU',elapsed.toString()+'s')),const SizedBox(width:8),
          Expanded(child:stat('CHECKPOINT',(checkpoint*100).round().toString()+'%')),
        ]),
        const SizedBox(height:10),ClipRRect(borderRadius:BorderRadius.circular(12),child:LinearProgressIndicator(value:progress,minHeight:7,backgroundColor:Colors.white24,color:const Color(0xFFFFD166))),
      ])),
      const SizedBox(height:11),
      Container(height:350,clipBehavior:Clip.antiAlias,decoration:BoxDecoration(color:const Color(0xFF081226),borderRadius:BorderRadius.circular(19),border:Border.all(color:const Color(0xFF456A92))),child:HtmlElementView(viewType:viewType)),
      const SizedBox(height:7),
      Text('MAP: '+mapName+'  •  '+widget.players.length.toString()+'/30 PEMAIN',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white54,fontSize:9,fontWeight:FontWeight.w900,letterSpacing:.8)),
      const SizedBox(height:12),
      if(!finished)...[
        const Text('GAME CONTROLS',style:TextStyle(color:Colors.white70,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2)),const SizedBox(height:8),
        Row(children:[
          Expanded(child:control(Icons.chevron_left_rounded,'KIRI',()=>move(-1))),const SizedBox(width:8),
          Expanded(child:control(Icons.keyboard_double_arrow_up_rounded,jumping?'JUMP!':'JUMP',jump,primary:true)),const SizedBox(width:8),
          Expanded(child:control(Icons.chevron_right_rounded,'KANAN',()=>move(1))),
        ]),
        const SizedBox(height:7),const Text('Lintasan bergerak otomatis. Pindah jalur dan lompat untuk melewati obstacle.',textAlign:TextAlign.center,style:TextStyle(color:Colors.white54,fontSize:10)),
      ]else Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFF145C4B),borderRadius:BorderRadius.circular(14)),child:const Text('FINISH! Hasil balapanmu sudah tercatat.',textAlign:TextAlign.center,style:TextStyle(color:Colors.white,fontWeight:FontWeight.w900))),
      const SizedBox(height:16),
      Row(children:[const Expanded(child:Text('LIVE RACE LEADERBOARD',style:TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w900,letterSpacing:.6))),Text(sorted.where((p)=>p['obby_finished_at']!=null).length.toString()+'/30 FINISHED',style:const TextStyle(color:Color(0xFF70E2B2),fontSize:9,fontWeight:FontWeight.w900))]),
      const SizedBox(height:8),for(var i=0;i<sorted.length;i++)rankRow(sorted[i],i),
      if(widget.isHost)Padding(padding:const EdgeInsets.only(top:12),child:SizedBox(height:46,child:OutlinedButton.icon(onPressed:widget.onFinish,icon:const Icon(Icons.flag_rounded),label:const Text('AKHIRI PERTANDINGAN'),style:OutlinedButton.styleFrom(foregroundColor:const Color(0xFFFFD166),side:const BorderSide(color:Color(0x66FFD166)),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)))))),
    ]));
  }
  Widget pill(String label)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:6),decoration:BoxDecoration(color:const Color(0xFF70E2B2).withOpacity(.15),borderRadius:BorderRadius.circular(30),border:Border.all(color:const Color(0xFF70E2B2).withOpacity(.4))),child:Text(label,style:const TextStyle(color:Color(0xFF9AF0C7),fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.8)));
  Widget stat(String label,String value)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:9),decoration:BoxDecoration(color:Colors.black.withOpacity(.17),borderRadius:BorderRadius.circular(11)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:Colors.white60,fontSize:7,fontWeight:FontWeight.w900,letterSpacing:.7)),const SizedBox(height:3),Text(value,style:const TextStyle(color:Color(0xFFFFD166),fontSize:15,fontWeight:FontWeight.w900))]));
  Widget control(IconData icon,String label,VoidCallback action,{bool primary=false})=>SizedBox(height:62,child:ElevatedButton(onPressed:action,style:ElevatedButton.styleFrom(backgroundColor:primary?const Color(0xFFFFD166):const Color(0xFF263B5C),foregroundColor:primary?const Color(0xFF1D2944):Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15),side:BorderSide(color:primary?const Color(0xFFFFE4A0):const Color(0xFF486386)))),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,size:24),const SizedBox(height:2),Text(label,style:const TextStyle(fontSize:9,fontWeight:FontWeight.w900,letterSpacing:.7))])));
  Widget rankRow(Map<String,dynamic> p,int i){
    final id=p['user_id']?.toString()??'',v=(p['obby_progress'] as num?)?.toDouble()??0,done=p['obby_finished_at']!=null,mine=id==widget.userId;
    final name=(p['display_name']??'Pemain').toString(),points=(p['score'] as num?)?.toInt()??(v*500).round();
    return Container(margin:const EdgeInsets.only(bottom:6),padding:const EdgeInsets.symmetric(horizontal:10,vertical:9),decoration:BoxDecoration(color:mine?const Color(0xFF234A59):Colors.white.withOpacity(.055),borderRadius:BorderRadius.circular(12),border:Border.all(color:mine?const Color(0xFF58C9B0):Colors.white.withOpacity(.07))),child:Row(children:[
      SizedBox(width:22,child:Text((i+1).toString(),style:TextStyle(color:i==0?const Color(0xFFFFD166):Colors.white54,fontWeight:FontWeight.w900))),
      CircleAvatar(radius:13,backgroundColor:done?const Color(0xFFFFD166):const Color(0xFF6377B4),child:Icon(done?Icons.flag_rounded:Icons.person_rounded,color:const Color(0xFF1C2944),size:14)),
      const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(name+(mine?' • KAMU':''),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w800)),
        const SizedBox(height:4),ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:v,minHeight:4,backgroundColor:Colors.white12,color:done?const Color(0xFFFFD166):const Color(0xFF70E2B2))),
      ])),
      const SizedBox(width:8),Text(done?points.toString()+' PTS':(v*100).round().toString()+'%',style:const TextStyle(color:Color(0xFFFFD166),fontSize:9,fontWeight:FontWeight.w900)),
    ]));
  }
}
