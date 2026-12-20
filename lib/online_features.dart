import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

const blue=Color(0xFF1769AA), ink=Color(0xFF10243A), muted=Color(0xFF718096);
final db=Supabase.instance.client;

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
    try{final id=await db.rpc('create_direct_conversation',params:{'target_user':p['id']});if(context.mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>ChatPage(id:id.toString(),title:p['display_name']??'گفت‌وگو')));}
    catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('خطا: '+e.toString())));}
   })).toList());
  });
 }
}
class ChatPage extends StatefulWidget{
 final String id,title;const ChatPage({super.key,required this.id,required this.title});
 @override State<ChatPage> createState()=>_ChatPageState();
}
class _ChatPageState extends State<ChatPage>{
 final text=TextEditingController();bool busy=false;
 @override void dispose(){text.dispose();super.dispose();}
 Future<void> send()async{final u=db.auth.currentUser,b=text.text.trim();if(u==null||b.isEmpty||busy)return;setState(()=>busy=true);try{await db.from('messages').insert({'conversation_id':widget.id,'sender_id':u.id,'body':b});text.clear();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:Column(children:[
  Expanded(child:StreamBuilder<List<Map<String,dynamic>>>(stream:db.from('messages').stream(primaryKey:['id']).eq('conversation_id',widget.id).order('created_at'),builder:(context,s){
   if(!s.hasData)return const Center(child:CircularProgressIndicator());
   final me=db.auth.currentUser?.id;return ListView(children:s.data!.map((m)=>Align(alignment:m['sender_id']==me?Alignment.centerLeft:Alignment.centerRight,child:Container(margin:const EdgeInsets.all(5),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14)),child:Text(m['body']??'')))).toList());
  })),
  SafeArea(child:Row(children:[Expanded(child:Padding(padding:const EdgeInsets.all(8),child:TextField(controller:text,decoration:const InputDecoration(hintText:'پیام بنویس...')))),IconButton(onPressed:busy?null:send,icon:const Icon(Icons.send,color:blue))]))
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
   try{if(signup){final r=await db.auth.signUp(email:email.text.trim(),password:pass.text);if(r.user!=null)await db.from('profiles').upsert({'id':r.user!.id,'display_name':name.text.trim().isEmpty?'کاربر افغانستان من':name.text.trim()});}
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
   const Card(child:ListTile(leading:Icon(Icons.admin_panel_settings),title:Text('مرکز مدیریت'),subtitle:Text('دسترسی مدیر هنوز تنظیم نشده است'))),
  ]);
 }
}
