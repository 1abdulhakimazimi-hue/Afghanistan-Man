import 'dart:io';
import 'dart:async';
import 'dart:typed_data';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:file_save_directory/file_save_directory.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'call_page.dart';
import 'package:nsfw_detect/nsfw_detect.dart';
import 'e2ee_service.dart';

const blue=Color(0xFF1769AA), ink=Color(0xFF10243A), muted=Color(0xFF718096);
final db=Supabase.instance.client;

Future<void>? _nsfwInitFuture;
Future<void> _ensureNsfwReady() async {
  _nsfwInitFuture ??= NsfwDetector.instance.init(const NsfwInitOptions(
    preloadModels: [ModelIds.openNsfw2],
    downloadIfMissing: [ModelIds.openNsfw2],
  )).then((_) {});
  try {
    await _nsfwInitFuture;
  } catch (_) {
    _nsfwInitFuture = null;
    rethrow;
  }
}

class ShortVideoPage extends StatefulWidget {
 const ShortVideoPage({super.key});
 @override State<ShortVideoPage> createState()=>_ShortVideoPageState();
}
class _ShortVideoPageState extends State<ShortVideoPage>{
 bool busy=false;
 void note(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
 Future<void> upload() async {
  final user=db.auth.currentUser;
  if(user==null){note('ابتدا وارد حساب شو.');return;}
  final picked=await ImagePicker().pickVideo(source:ImageSource.gallery,maxDuration:const Duration(minutes:5));
  if(picked==null)return;
  setState(()=>busy=true);
  try{
   await _ensureNsfwReady();
   final scan=await NsfwDetector.instance.scanFile(picked.path);
   if(scan.status!=ScanStatus.completed)throw Exception('تشخیص خودکار آماده نشد؛ ویدئو بارگذاری نشد.');
   if(scan.isNsfw){await db.from('moderation_events').insert({'user_id':user.id,'media_type':'video','media_name':picked.name,'confidence':scan.topConfidence,'action':'blocked'});if(mounted)note('ویدئوی دارای محتوای +۱۸ تشخیص شد و بارگذاری نشد.');return;}
   final path=user.id+'/'+DateTime.now().microsecondsSinceEpoch.toString()+'_'+picked.name;
   await db.storage.from('afm-videos').upload(path,File(picked.path));
   final url=db.storage.from('afm-videos').getPublicUrl(path);
   await db.from('videos').insert({'owner_id':user.id,'caption':'','video_url':url});
   if(mounted)note('ویدئو بارگذاری شد.');
  }catch(e){if(mounted)note('خطا در بارگذاری: '+e.toString());}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>Scaffold(backgroundColor:Colors.transparent,
  floatingActionButton:FloatingActionButton.extended(onPressed:busy?null:upload,backgroundColor:blue,icon:const Icon(Icons.upload),label:Text(busy?'در حال بارگذاری':'بارگذاری ویدئو')),
  body:StreamBuilder<List<Map<String,dynamic>>>(stream:db.from('videos').stream(primaryKey:['id']).order('created_at',ascending:false),builder:(context,s){
   if(s.hasError)return Center(child:Text('خطا: '+s.error.toString()));
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   if(s.data!.isEmpty)return const Center(child:Text('هنوز ویدئویی نشر نشده است.'));
   return ListView(padding:const EdgeInsets.only(bottom:90),children:s.data!.map((r)=>_VideoCard(url:r['video_url'] as String)).toList());
  }));
}
class _VideoCard extends StatefulWidget{
 final String url; const _VideoCard({required this.url});
 @override State<_VideoCard> createState()=>_VideoCardState();
}
class _VideoCardState extends State<_VideoCard>{
 late VideoPlayerController c; bool ready=false;
 @override void initState(){super.initState();c=VideoPlayerController.networkUrl(Uri.parse(widget.url))..initialize().then((_){if(mounted)setState(()=>ready=true);});}
 @override void dispose(){c.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Card(margin:const EdgeInsets.all(10),clipBehavior:Clip.antiAlias,child:AspectRatio(aspectRatio:ready?c.value.aspectRatio:16/9,child:ready?GestureDetector(onTap:(){setState(()=>c.value.isPlaying?c.pause():c.play());},child:Stack(alignment:Alignment.center,children:[VideoPlayer(c),if(!c.value.isPlaying)const Icon(Icons.play_circle_fill,size:64,color:Colors.white)])):const Center(child:CircularProgressIndicator())));
}

class MarketPage extends StatefulWidget{
 const MarketPage({super.key}); @override State<MarketPage> createState()=>_MarketPageState();
}
class _MarketPageState extends State<MarketPage>{
 String category='همه',search='';
 final cats=['همه','موتر','خانه','موبایل','لباس','دیگر'];
 void note(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
 Future<void> add()async{
  final user=db.auth.currentUser;if(user==null){note('برای ثبت آگهی وارد حساب شو.');return;}
  final t=TextEditingController(),d=TextEditingController(),p=TextEditingController(),city=TextEditingController();String cat='دیگر';
  final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,sd)=>AlertDialog(title:const Text('ثبت آگهی'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
   TextField(controller:t,decoration:const InputDecoration(labelText:'عنوان کالا')),
   TextField(controller:d,decoration:const InputDecoration(labelText:'توضیحات'),maxLines:3),
   TextField(controller:p,decoration:const InputDecoration(labelText:'قیمت افغانی'),keyboardType:TextInputType.number),
   TextField(controller:city,decoration:const InputDecoration(labelText:'شهر')),
   DropdownButtonFormField<String>(value:cat,items:cats.where((x)=>x!='همه').map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(v)=>sd(()=>cat=v??'دیگر')),
  ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('لغو')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('ثبت'))])));
  if(ok==true&&t.text.trim().length>=3){
   try{await db.from('listings').insert({'owner_id':user.id,'title':t.text.trim(),'description':d.text.trim(),'category':cat,'price':num.tryParse(p.text),'currency':'AFN','city':city.text.trim()});note('آگهی ثبت شد.');}
   catch(e){note('خطا: '+e.toString());}
  }else if(ok==true){note('عنوان آگهی کوتاه است.');}
  t.dispose();d.dispose();p.dispose();city.dispose();
 }
 @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(14),children:[
  const Text('بازار افغانستان',style:TextStyle(fontSize:23,fontWeight:FontWeight.bold,color:ink)),
  const SizedBox(height:12),TextField(onChanged:(v)=>setState(()=>search=v.toLowerCase()),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'جست‌وجوی آگهی')),
  Wrap(spacing:6,children:cats.map((c)=>ChoiceChip(label:Text(c),selected:category==c,onSelected:(_)=>setState(()=>category=c))).toList()),
  StreamBuilder<List<Map<String,dynamic>>>(stream:db.from('listings').stream(primaryKey:['id']).order('created_at',ascending:false),builder:(context,s){
   if(s.hasError)return Text('خطا: '+s.error.toString());if(!s.hasData)return const Center(child:CircularProgressIndicator());
   final rows=s.data!.where((r)=>(category=='همه'||r['category']==category)&&(r['title'].toString().toLowerCase().contains(search))).toList();
   if(rows.isEmpty)return const Padding(padding:EdgeInsets.all(24),child:Text('آگهی‌ای پیدا نشد.'));
   return Column(children:rows.map((r)=>Card(child:ListTile(title:Text(r['title']),subtitle:Text(r['description']??''),trailing:Text(r['price']==null?'توافقی':r['price'].toString()+' افغانی')))).toList());
  }),
  const SizedBox(height:12),FilledButton.icon(onPressed:add,icon:const Icon(Icons.add),label:const Text('ثبت آگهی تازه')),
 ]);
}

class MessagesPage extends StatelessWidget{
 const MessagesPage({super.key});
 @override Widget build(BuildContext context){
  final user=db.auth.currentUser;if(user==null)return const Center(child:Text('برای پیام‌رسانی ابتدا وارد حساب شو.'));
  return FutureBuilder<List<Map<String,dynamic>>>(future:db.from('profiles').select('id,display_name').neq('id',user.id),builder:(context,s){
   if(s.hasError)return Center(child:Text('خطا: '+s.error.toString()));if(!s.hasData)return const Center(child:CircularProgressIndicator());
   return ListView(children:s.data!.map((p)=>ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:Text(p['display_name']??'کاربر'),subtitle:const Text('شروع گفت‌وگوی خصوصی'),onTap:()async{
    try{final id=await db.rpc('create_direct_conversation',params:{'target_user':p['id']});if(context.mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>ChatPage(id:id.toString(),title:p['display_name']??'گفت‌وگو',remoteUserId:p['id'].toString())));}
    catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('خطا: '+e.toString())));}
   })).toList());
  });
 }
}
class ChatPage extends StatefulWidget{
 final String id,title,remoteUserId;const ChatPage({super.key,required this.id,required this.title,required this.remoteUserId});
 @override State<ChatPage> createState()=>_ChatPageState();
}
class _ChatPageState extends State<ChatPage>{
 final text=TextEditingController();
 final recorder=AudioRecorder();
 final player=AudioPlayer();
 final e2ee=E2eeService();
 bool encryptionReady=false;
 StreamSubscription<List<Map<String,dynamic>>>? callSubscription;
 final Set<String> handledCallOffers=<String>{};
 bool busy=false,recording=false;
 final Set<String> autoSavedMedia=<String>{};
 @override void initState(){super.initState();_watchIncomingCalls();_prepareEncryption();}
 @override void dispose(){callSubscription?.cancel();text.dispose();recorder.dispose();player.dispose();super.dispose();}
 void note(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<void> _prepareEncryption()async{
  final user=db.auth.currentUser;if(user==null)return;
  try{await e2ee.ensurePublished(user.id);await e2ee.peerFingerprint(widget.remoteUserId);if(mounted)setState(()=>encryptionReady=true);}
  catch(e){if(mounted){setState(()=>encryptionReady=false);note('برای رمزگذاری، طرف مقابل باید یک‌بار وارد همین گفت‌وگو شود.');}}
 }
 Future<void> _showPeerFingerprint()async{
  try{final value=await e2ee.peerFingerprint(widget.remoteUserId);if(!mounted)return;showDialog(context:context,builder:(ctx)=>AlertDialog(title:const Text('اثر انگشت کلید امنیتی'),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('این کد را از یک راه دیگر با طرف مقابل مقایسه کن. اگر کدها برابر نبود، پیام محرمانه نفرست.'),const SizedBox(height:12),SelectableText(value,style:const TextStyle(fontWeight:FontWeight.bold))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('بستن'))]));}
  catch(e){note(e.toString());}
 }
 void _watchIncomingCalls(){
  final me=db.auth.currentUser?.id;if(me==null)return;
  callSubscription=db.from('call_signals').stream(primaryKey:['id']).eq('conversation_id',widget.id).eq('recipient_id',me).listen((rows){
   for(final row in rows){
    if(row['event_type']!='offer'||row['sender_id']==me||!handledCallOffers.add(row['id'].toString()))continue;
    final created=DateTime.tryParse(row['created_at']?.toString()??'');
    if(created==null||created.isBefore(DateTime.now().toUtc().subtract(const Duration(minutes:2))))continue;
    WidgetsBinding.instance.addPostFrameCallback((_)=>_promptIncomingCall(row));
   }
  });
 }
 Future<void> _promptIncomingCall(Map<String,dynamic> row)async{
  if(!mounted)return;
  final payload=Map<String,dynamic>.from(row['payload'] as Map? ?? {});
  final video=payload['video']==true;
  final accepted=await showDialog<bool>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(
   title:Text(video?'تماس تصویری ورودی':'تماس صوتی ورودی'),
   content:Text('کاربر ${widget.title} با تو تماس می‌گیرد.'),
   actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('رد تماس')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('پاسخ دادن'))],
  ));
  final me=db.auth.currentUser?.id;if(me==null)return;
  if(accepted==true){
   if(!mounted)return;
   await Navigator.push(context,MaterialPageRoute(builder:(_)=>CallPage(conversationId:widget.id,remoteUserId:row['sender_id'].toString(),title:widget.title,video:video,incomingOffer:row)));
  }else{
   try{await db.from('call_signals').insert({'conversation_id':widget.id,'call_id':row['call_id'],'sender_id':me,'recipient_id':row['sender_id'],'event_type':'reject','payload':{}});}catch(_){ }
  }
 }
 Future<void> _startCall(bool video)async{
  final me=db.auth.currentUser?.id;if(me==null){note('برای تماس وارد حساب شو.');return;}
  if(widget.remoteUserId==me){note('تماس با حساب خودت ممکن نیست.');return;}
  await Navigator.push(context,MaterialPageRoute(builder:(_)=>CallPage(conversationId:widget.id,remoteUserId:widget.remoteUserId,title:widget.title,video:video)));
 }
 Future<void> _uploadFile(String path,String name,String type,{String body=''})async{
  final u=db.auth.currentUser;if(u==null)return;
  setState(()=>busy=true);
  try{
   if(type=='image'||type=='video'){
    await _ensureNsfwReady();
    final scan=await NsfwDetector.instance.scanFile(path);
    if(scan.status!=ScanStatus.completed)throw Exception('تشخیص خودکار آماده نشد؛ رسانه ارسال نشد.');
    if(scan.isNsfw){await db.from('moderation_events').insert({'user_id':u.id,'media_type':type,'media_name':name,'confidence':scan.topConfidence,'action':'blocked'});note('محتوای +۱۸ تشخیص شد؛ این رسانه ارسال نشد.');return;}
   }
   final encrypted=await e2ee.encryptBytes(localId:u.id,peerId:widget.remoteUserId,conversationId:widget.id,plaintext:await File(path).readAsBytes());
   if(mounted)setState(()=>encryptionReady=true);
   final objectPath='${u.id}/${DateTime.now().microsecondsSinceEpoch}_$name.enc';
   await db.storage.from('afm-chat-media').uploadBinary(objectPath,Uint8List.fromList(encrypted.bytes));
   await db.from('messages').insert({'conversation_id':widget.id,'sender_id':u.id,'body':body.isEmpty?'🔒 رسانه رمزگذاری‌شده':body,'media_url':objectPath,'media_type':type,'media_name':name,'nonce':encrypted.nonce,'encryption_version':1,'sender_key_version':1});
  }catch(e){note('ارسال فایل ناموفق بود: $e');}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> attach(bool video)async{
  if(db.auth.currentUser==null){note('ابتدا وارد حساب شو.');return;}
  final x=video?await ImagePicker().pickVideo(source:ImageSource.gallery):await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:82);
  if(x!=null)await _uploadFile(x.path,x.name,video?'video':'image');
 }
 Future<void> toggleRecording()async{
  if(busy)return;
  if(!recording){
   try{
    if(!await recorder.hasPermission()){note('اجازه استفاده از میکروفون داده نشد.');return;}
    final path='${Directory.systemTemp.path}/afm_voice_${DateTime.now().microsecondsSinceEpoch}.m4a';
    await recorder.start(const RecordConfig(encoder:AudioEncoder.aacLc),path:path);
    setState(()=>recording=true);
   }catch(e){note('شروع ضبط صدا ناموفق بود: $e');}
  }else{
   try{
    final path=await recorder.stop();setState(()=>recording=false);
    if(path!=null)await _uploadFile(path,'voice_${DateTime.now().millisecondsSinceEpoch}.m4a','audio');
   }catch(e){note('ارسال پیام صوتی ناموفق بود: $e');}
  }
 }
 Future<void> send()async{
  final u=db.auth.currentUser,b=text.text.trim();if(u==null||b.isEmpty||busy)return;
  setState(()=>busy=true);
  try{
   final encrypted=await e2ee.encryptText(localId:u.id,peerId:widget.remoteUserId,conversationId:widget.id,plaintext:b);
   if(mounted)setState(()=>encryptionReady=true);
   await db.from('messages').insert({'conversation_id':widget.id,'sender_id':u.id,'body':'🔒 پیام رمزگذاری‌شده','ciphertext':encrypted.ciphertext,'nonce':encrypted.nonce,'encryption_version':1,'sender_key_version':1});
   text.clear();
  }catch(e){note('پیام رمزگذاری یا ارسال نشد: $e');}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Future<List<int>> _downloadDecrypted(Map<String,dynamic> message)async{
  final me=db.auth.currentUser?.id;if(me==null)throw Exception('ابتدا وارد حساب شو.');
  final path=message['media_url'] as String?;
  final nonce=message['nonce'] as String?;
  if(path==null||nonce==null)throw Exception('رسانه رمزگذاری نشده یا ناقص است.');
  final url=await db.storage.from('afm-chat-media').createSignedUrl(path,3600);
  final response=await http.get(Uri.parse(url));
  if(response.statusCode!=200)throw Exception('دریافت فایل ناموفق بود.');
  final sender=message['sender_id'].toString();
  final peer=sender==me?widget.remoteUserId:sender;
  return e2ee.decryptBytes(localId:me,peerId:peer,conversationId:widget.id,ciphertext:response.bodyBytes,nonce:nonce);
 }
 Future<void> playVoice(Map<String,dynamic> message)async{
  try{
   final bytes=await _downloadDecrypted(message);
   final path='${Directory.systemTemp.path}/afm_voice_play_${DateTime.now().microsecondsSinceEpoch}.m4a';
   await File(path).writeAsBytes(bytes);
   await player.stop();
   await player.play(DeviceFileSource(path));
  }catch(e){note('پخش پیام صوتی ناموفق بود: $e');}
 }
 Future<void> saveMedia(Map<String,dynamic> message)async{
  try{
   final type=message['media_type'] as String? ?? '';
   final originalName=message['media_name'] as String? ?? 'رسانه';
   final bytes=await _downloadDecrypted(message);
   if(type=='audio'){
    await FileSaveDirectory.instance.saveFile(fileName:originalName,fileBytes:Uint8List.fromList(bytes),location:SaveLocation.music,openAfterSave:false);
    note('پیام صوتی رمزگشایی و در پوشه موسیقی ذخیره شد.');
    return;
   }
   final ext=originalName.contains('.')?originalName.split('.').last:(type=='video'?'mp4':'jpg');
   final path='${Directory.systemTemp.path}/afm_save_${DateTime.now().microsecondsSinceEpoch}.$ext';
   await File(path).writeAsBytes(bytes);
   await _ensureNsfwReady();
   final scan=await NsfwDetector.instance.scanFile(path);
   if(scan.status!=ScanStatus.completed)throw Exception('تشخیص خودکار آماده نشد؛ رسانه ذخیره نشد.');
   if(scan.isNsfw){
    final me=db.auth.currentUser?.id;
    if(me!=null)await db.from('moderation_events').insert({'user_id':me,'media_type':type,'media_name':originalName,'confidence':scan.topConfidence,'action':'blocked'});
    await File(path).delete();
    note('رسانه ورودی دارای محتوای +۱۸ تشخیص شد و در گالری ذخیره نشد.');
    return;
   }
   final allowed=await Gal.requestAccess();
   if(!allowed)throw Exception('اجازه ذخیره در گالری داده نشد');
   if(type=='video')await Gal.putVideo(path);else if(type=='image')await Gal.putImage(path);
   note('رسانه رمزگشایی و در گالری گوشی ذخیره شد.');
  }catch(e){note('ذخیره رسانه ناموفق بود: $e');}
 }
 Widget _messageMedia(Map<String,dynamic> m){
  final path=m['media_url'] as String?,type=m['media_type'] as String?;
  if(path!=null&&type!=null){
   if(type=='audio')return Row(mainAxisSize:MainAxisSize.min,children:[IconButton(onPressed:()=>playVoice(m),icon:const Icon(Icons.play_circle_fill,color:blue)),const Text('پیام صوتی رمزگذاری‌شده'),IconButton(tooltip:'ذخیره در موسیقی',onPressed:()=>saveMedia(m),icon:const Icon(Icons.download))]);
   return Row(mainAxisSize:MainAxisSize.min,children:[Icon(type=='video'?Icons.videocam:Icons.image,color:blue),const SizedBox(width:6),Flexible(child:Text(m['media_name']??'رسانه رمزگذاری‌شده')),IconButton(tooltip:'ذخیره در گالری',onPressed:()=>saveMedia(m),icon:const Icon(Icons.download))]);
  }
  final encrypted=m['ciphertext'] as String?;
  if(encrypted!=null){
   final me=db.auth.currentUser?.id??'';final sender=m['sender_id'].toString();final peer=sender==me?widget.remoteUserId:sender;
   return FutureBuilder<String>(future:e2ee.decryptText(localId:me,peerId:peer,conversationId:widget.id,ciphertext:encrypted,nonce:m['nonce'].toString()),builder:(context,s){
    if(s.hasError)return const Text('این پیام رمزگذاری‌شده باز نشد.');
    if(!s.hasData)return const Text('در حال رمزگشایی پیام...');
    return Text(s.data!);
   });
  }
  return Text(m['body']??'');
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Row(mainAxisSize:MainAxisSize.min,children:[Flexible(child:Text(widget.title)),const SizedBox(width:6),Icon(encryptionReady?Icons.lock:Icons.lock_outline,size:16,color:encryptionReady?Colors.green:Colors.orange)]),actions:[IconButton(tooltip:'اثر انگشت کلید رمزگذاری',onPressed:_showPeerFingerprint,icon:const Icon(Icons.verified_user_outlined)),IconButton(tooltip:'تماس صوتی',onPressed:()=>_startCall(false),icon:const Icon(Icons.call)),IconButton(tooltip:'تماس تصویری',onPressed:()=>_startCall(true),icon:const Icon(Icons.videocam))]),body:Column(children:[
  Expanded(child:StreamBuilder<List<Map<String,dynamic>>>(stream:db.from('messages').stream(primaryKey:['id']).eq('conversation_id',widget.id).order('created_at'),builder:(context,s){
   if(s.hasError)return Center(child:Text('خطا در دریافت پیام‌ها: ${s.error}'));
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   final me=db.auth.currentUser?.id;
   WidgetsBinding.instance.addPostFrameCallback((_) {
    for(final m in s.data!) {
     final mediaPath=m['media_url'] as String?;
     final mediaType=m['media_type'] as String?;
     if(m['sender_id']!=me && mediaPath!=null && (mediaType=='image'||mediaType=='video'||mediaType=='audio') && autoSavedMedia.add(mediaPath)) {
      saveMedia(m);
     }
    }
   });
   return ListView(children:s.data!.map((m)=>Align(alignment:m['sender_id']==me?Alignment.centerLeft:Alignment.centerRight,child:Container(margin:const EdgeInsets.all(5),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14)),child:_messageMedia(m)))).toList());
  })),
  SafeArea(child:Row(children:[
   IconButton(tooltip:'عکس',onPressed:busy?null:()=>attach(false),icon:const Icon(Icons.image,color:blue)),
   IconButton(tooltip:'ویدئو',onPressed:busy?null:()=>attach(true),icon:const Icon(Icons.video_library,color:blue)),
   IconButton(tooltip:recording?'پایان ضبط و ارسال':'ضبط پیام صوتی',onPressed:busy?null:toggleRecording,icon:Icon(recording?Icons.stop_circle:Icons.mic,color:recording?Colors.red:blue)),
   Expanded(child:Padding(padding:const EdgeInsets.all(8),child:TextField(controller:text,decoration:const InputDecoration(hintText:'پیام بنویس...')))),
   IconButton(onPressed:busy?null:send,icon:const Icon(Icons.send,color:blue))
  ]))
 ]));
}

class ProfilePage extends StatefulWidget{
 const ProfilePage({super.key});@override State<ProfilePage> createState()=>_ProfilePageState();
}
class _ProfilePageState extends State<ProfilePage>{
 Future<void> auth()async{
  final email=TextEditingController(),pass=TextEditingController(),name=TextEditingController();bool signup=false;
  await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,sd)=>AlertDialog(title:Text(signup?'ثبت‌نام':'ورود'),content:Column(mainAxisSize:MainAxisSize.min,children:[
   if(signup)TextField(controller:name,decoration:const InputDecoration(labelText:'نام نمایشی')),
   TextField(controller:email,decoration:const InputDecoration(labelText:'ایمیل')),
   TextField(controller:pass,obscureText:true,decoration:const InputDecoration(labelText:'رمز عبور')),
   TextButton(onPressed:()=>sd(()=>signup=!signup),child:Text(signup?'ورود به حساب':'ساخت حساب تازه')),
  ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('بستن')),FilledButton(onPressed:()async{
   try{if(signup){final r=await db.auth.signUp(email:email.text.trim(),password:pass.text,data:{'display_name':name.text.trim().isEmpty?'کاربر افغانستان من':name.text.trim()});}
   else{final r=await db.auth.signInWithPassword(email:email.text.trim(),password:pass.text);if(r.user!=null)await db.from('profiles').upsert({'id':r.user!.id,'display_name':'کاربر افغانستان من'});}
   if(ctx.mounted)Navigator.pop(ctx);if(mounted)setState((){});
   }catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text('خطا: '+e.toString())));}
  },child:Text(signup?'ثبت‌نام':'ورود'))])));
  email.dispose();pass.dispose();name.dispose();
 }
 @override Widget build(BuildContext context){
  final u=db.auth.currentUser;
  return ListView(padding:const EdgeInsets.all(16),children:[
   Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:Text(u?.email??'حساب کاربری'),subtitle:Text(u==null?'برای استفاده وارد شو':'حساب فعال'),onTap:auth)),
   if(u!=null)Card(child:ListTile(leading:const Icon(Icons.logout),title:const Text('خروج از حساب'),onTap:()async{await db.auth.signOut();if(mounted)setState((){});})),
   const Card(child:ListTile(leading:Icon(Icons.language),title:Text('زبان برنامه'),subtitle:Text('دری، پشتو و انگلیسی'))),
   Card(child:ListTile(leading:const Icon(Icons.admin_panel_settings),title:const Text('مرکز مدیریت'),subtitle:const Text('گزارش‌ها و بررسی محتوا'),onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AdminPanelPage())))),
  ]);
 }
}


class NotificationPage extends StatelessWidget {
 const NotificationPage({super.key});
 @override Widget build(BuildContext context) {
  final user=db.auth.currentUser;
  if(user==null)return const Scaffold(body:Center(child:Text('برای دیدن اعلان‌ها وارد حساب شو.')));
  return Scaffold(appBar:AppBar(title:const Text('اعلان‌ها')),body:StreamBuilder<List<Map<String,dynamic>>>(
   stream:db.from('notifications').stream(primaryKey:['id']).eq('user_id',user.id).order('created_at',ascending:false),
   builder:(context,s){
    if(s.hasError)return Center(child:Text('خطا در اعلان‌ها: ${s.error}'));
    if(!s.hasData)return const Center(child:CircularProgressIndicator());
    if(s.data!.isEmpty)return const Center(child:Text('هنوز اعلانی نداری.'));
    return ListView(children:s.data!.map((n)=>ListTile(
     leading:Icon(n['kind']=='message'?Icons.chat_bubble:Icons.notifications,color:blue),
     title:Text(n['title']??'اعلان تازه'),
     subtitle:Text(n['body']??''),
     tileColor:n['read_at']==null?const Color(0xFFEAF3FC):null,
     onTap:()async{
      if(n['read_at']==null)await db.from('notifications').update({'read_at':DateTime.now().toUtc().toIso8601String()}).eq('id',n['id']);
      if((n['kind']=='call'||n['kind']=='message')&&context.mounted){
       final data=Map<String,dynamic>.from(n['data'] as Map? ?? {});
       final conversationId=data['conversation_id']?.toString();
       final actorId=n['actor_id']?.toString();
       if(conversationId!=null&&actorId!=null)Navigator.push(context,MaterialPageRoute(builder:(_)=>ChatPage(id:conversationId,title:'گفت‌وگو',remoteUserId:actorId)));
      }
     },
    )).toList());
   }));
 }
}

class AdminPanelPage extends StatelessWidget {
 const AdminPanelPage({super.key});
 @override Widget build(BuildContext context) {
  final user=db.auth.currentUser;
  if(user==null)return const Scaffold(body:Center(child:Text('ابتدا وارد حساب شو.')));
  return FutureBuilder<Map<String,dynamic>?>(
   future:db.from('profiles').select('role').eq('id',user.id).maybeSingle(),
   builder:(context,role){
    if(!role.hasData)return const Scaffold(body:Center(child:CircularProgressIndicator()));
    if(role.data?['role']!='admin')return const Scaffold(body:Center(child:Text('این بخش فقط برای مدیر اصلی برنامه است.')));
    return DefaultTabController(length:3,child:Scaffold(
     appBar:AppBar(title:const Text('پنل مدیریت'),bottom:const TabBar(tabs:[
      Tab(icon:Icon(Icons.flag_outlined),text:'گزارش‌ها'),
      Tab(icon:Icon(Icons.people_outline),text:'کاربران'),
      Tab(icon:Icon(Icons.shield_outlined),text:'تشخیص خودکار'),
     ])),
     body:TabBarView(children:[_AdminReportsView(adminId:user.id),_AdminUsersView(adminId:user.id),const _AutoModerationView()]),
    ));
   });
 }
}

class _AdminReportsView extends StatelessWidget {
 final String adminId;
 const _AdminReportsView({required this.adminId});
 @override Widget build(BuildContext context)=>StreamBuilder<List<Map<String,dynamic>>>(
  stream:db.from('moderation_reports').stream(primaryKey:['id']).order('created_at',ascending:false),
  builder:(context,s){
   if(s.hasError)return Center(child:Text('خطا: ${s.error}'));
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   if(s.data!.isEmpty)return const Center(child:Text('گزارش بررسی‌نشده وجود ندارد.'));
   return ListView(children:s.data!.map((r)=>Card(margin:const EdgeInsets.all(8),child:ListTile(
    title:Text('${r['target_type']} — ${r['reason']}'),
    subtitle:Text('وضعیت: ${r['status']}'),
    trailing:PopupMenuButton<String>(onSelected:(v)async{
     if(v=='removed') {
      final table=switch(r['target_type']) {'post'=>'posts','video'=>'videos','listing'=>'listings','message'=>'messages',_=>null};
      if(table!=null) await db.from(table).delete().eq('id',r['target_id']);
     }
     await db.from('moderation_reports').update({'status':v,'reviewed_by':adminId,'reviewed_at':DateTime.now().toUtc().toIso8601String()}).eq('id',r['id']);
    },itemBuilder:(_)=>const [
     PopupMenuItem(value:'reviewing',child:Text('در حال بررسی')),
     PopupMenuItem(value:'approved',child:Text('تأیید')),
     PopupMenuItem(value:'removed',child:Text('حذف محتوا')),
     PopupMenuItem(value:'rejected',child:Text('رد گزارش')),
    ]),
   ))).toList());
  });
}

class _AdminUsersView extends StatelessWidget {
 final String adminId;
 const _AdminUsersView({required this.adminId});
 @override Widget build(BuildContext context)=>StreamBuilder<List<Map<String,dynamic>>>(
  stream:db.from('profiles').stream(primaryKey:['id']).order('created_at',ascending:false),
  builder:(context,s){
   if(s.hasError)return Center(child:Text('خطا در کاربران: ${s.error}'));
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   if(s.data!.isEmpty)return const Center(child:Text('هنوز کاربری ثبت‌نام نکرده است.'));
   return ListView(children:s.data!.map((p)=>Card(margin:const EdgeInsets.symmetric(horizontal:10,vertical:5),child:ListTile(
    leading:CircleAvatar(child:Icon(p['role']=='admin'?Icons.admin_panel_settings:Icons.person)),
    title:Text(p['display_name']??'کاربر'),
    subtitle:Text('${p['role']=='admin'?'مدیر':'کاربر'} • ${p['is_suspended']==true?'حساب تعلیق شده':'فعال'}\nشناسه: ${p['id']}'),
    isThreeLine:true,
    trailing:PopupMenuButton<String>(onSelected:(v)async{
     if(p['id']==adminId&&(v=='suspend'||v=='user')){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('نمی‌توانی دسترسی مدیر اصلی خودت را حذف کنی.')));
      return;
     }
     if(v=='suspend'){
      await db.from('profiles').update({'is_suspended':true,'suspension_reason':'محدودیت توسط مدیر','suspended_at':DateTime.now().toUtc().toIso8601String()}).eq('id',p['id']);
     }else if(v=='restore'){
      await db.from('profiles').update({'is_suspended':false,'suspension_reason':null,'suspended_at':null}).eq('id',p['id']);
     }else if(v=='admin'){
      await db.from('profiles').update({'role':'admin'}).eq('id',p['id']);
     }else if(v=='user'){
      await db.from('profiles').update({'role':'user'}).eq('id',p['id']);
     }
    },itemBuilder:(_)=>[
     if(p['is_suspended']==true)const PopupMenuItem(value:'restore',child:Text('رفع تعلیق')),
     if(p['is_suspended']!=true)const PopupMenuItem(value:'suspend',child:Text('تعلیق حساب')),
     if(p['role']!='admin')const PopupMenuItem(value:'admin',child:Text('تبدیل به مدیر')),
     if(p['role']=='admin'&&p['id']!=adminId)const PopupMenuItem(value:'user',child:Text('تبدیل به کاربر عادی')),
    ]),
   ))).toList());
  });
}


class _AutoModerationView extends StatelessWidget {
 const _AutoModerationView();
 @override Widget build(BuildContext context)=>StreamBuilder<List<Map<String,dynamic>>>(
  stream:db.from('moderation_events').stream(primaryKey:['id']).order('created_at',ascending:false),
  builder:(context,s){
   if(s.hasError)return Center(child:Text('خطا: ${s.error}'));
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   if(s.data!.isEmpty)return const Center(child:Text('هنوز موردی توسط تشخیص خودکار مسدود نشده است.'));
   return ListView(children:s.data!.map((e){
    final confidence=(e['confidence'] as num?)?.toStringAsFixed(2)??'نامشخص';
    return Card(margin:const EdgeInsets.symmetric(horizontal:10,vertical:5),child:ListTile(
     leading:const Icon(Icons.gpp_bad_outlined,color:Colors.deepOrange),
     title:Text('${e['media_type']=='video'?'ویدئو':'تصویر'} مسدود شد'),
     subtitle:Text('${e['media_name']}\nدرجه تشخیص: $confidence • شناسه کاربر: ${e['user_id']}'),
     isThreeLine:true,
    ));
   }).toList());
  });
}
