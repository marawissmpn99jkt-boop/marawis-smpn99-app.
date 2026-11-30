import 'package:material_ui/material_ui.dart';

class ObbyArenaPanel extends StatelessWidget {
  const ObbyArenaPanel({super.key,required this.roomId,required this.userId,required this.players,required this.isHost,required this.onFinish,required this.mapId,this.startedAt});
  final String roomId,userId,mapId;
  final List<Map<String,dynamic>> players;
  final bool isHost;
  final Future<void> Function() onFinish;
  final String? startedAt;
  @override Widget build(BuildContext context)=>Container(
    height:350,alignment:Alignment.center,
    decoration:BoxDecoration(color:const Color(0xFF101D2C),borderRadius:BorderRadius.circular(18)),
    padding:const EdgeInsets.all(20),
    child:const Text('Obby Arena 3D tersedia di versi web. Mode multiplayer lainnya tetap bisa dimainkan di aplikasi Android.',textAlign:TextAlign.center),
  );
}
