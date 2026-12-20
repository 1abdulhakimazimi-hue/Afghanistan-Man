import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'online_features.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: 'https://djmawrznnbruanjytcru.supabase.co', anonKey: 'sb_publishable_5rJkgdy7wkznk2gRremHug_0di_PJyM');
  runApp(const AfghanistanManApp());
}

const ink = Color(0xFF10243A);
const navy = Color(0xFF102D4F);
const blue = Color(0xFF1769AA);
const sky = Color(0xFFEAF3FC);
const gold = Color(0xFFE1B65B);
const page = Color(0xFFF5F7FA);
const muted = Color(0xFF718096);

class AfghanistanManApp extends StatelessWidget {
  const AfghanistanManApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'افغانستان من',
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: page,
      colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.light),
      appBarTheme: const AppBarTheme(
        backgroundColor: page, foregroundColor: ink, elevation: 0,
        centerTitle: false, surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: Colors.white, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: const Color(0xFFF1F5F9),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: blue, width: 1.4)),
      ),
    ),
    home: const Directionality(textDirection: TextDirection.rtl, child: MainShell()),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}
class _MainShellState extends State<MainShell> {
  int tab = 0;
  static const titles = ['افغانستان من', 'ویدئوها', 'بازار', 'پیام‌ها', 'حساب من'];
  StreamSubscription<List<Map<String,dynamic>>>? _notificationSubscription;
  StreamSubscription<AuthState>? _authSubscription;
  final Set<String> _seenNotificationIds=<String>{};
  late final DateTime _notificationStart;

  @override
  void initState() { super.initState(); _loadSavedPosts(); _watchLiveNotifications(); }

  void _watchLiveNotifications() {
    final client=Supabase.instance.client;
    _notificationStart=DateTime.now().toUtc();
    Future<void> attach(User? user) async {
      await _notificationSubscription?.cancel();
      _seenNotificationIds.clear();
      if(user==null)return;
      _notificationSubscription=client.from('notifications').stream(primaryKey:['id']).eq('user_id',user.id).listen((rows){
        for(final row in rows){
          final id=row['id'].toString();
          if(!_seenNotificationIds.add(id))continue;
          final created=DateTime.tryParse(row['created_at']?.toString()??'');
          if(created==null||!created.isAfter(_notificationStart)||!mounted)continue;
          _toast('${row['title']??'اعلان تازه'}: ${row['body']??''}');
        }
      });
    }
    unawaited(attach(client.auth.currentUser));
    _authSubscription=client.auth.onAuthStateChange.listen((state){unawaited(attach(state.session?.user));});
  }

  @override
  void dispose(){_notificationSubscription?.cancel();_authSubscription?.cancel();super.dispose();}

  Future<void> _loadSavedPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('afghanistan_man_posts');
    if (!mounted) return;
    if (saved != null) setState(() { FeedPage.posts..clear()..addAll(saved); });
  }

  Future<void> _savePosts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('afghanistan_man_posts', FeedPage.posts);
  }

  void _toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)));

  Future<void> _createPost() async {
    final controller = TextEditingController();
    final result = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFFD8E0E8), borderRadius: BorderRadius.circular(8)))),
            const SizedBox(height: 18),
            const Text('نشر مطلب تازه', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink)),
            const SizedBox(height: 14),
            TextField(controller: controller, autofocus: true, maxLines: 5, minLines: 3, decoration: const InputDecoration(hintText: 'فکر، خبر یا تجربه‌ات را بنویس...')),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              style: FilledButton.styleFrom(backgroundColor: blue, minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: const Text('ذخیره مطلب', style: TextStyle(fontWeight: FontWeight.bold))),
          ]),
        ),
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty && mounted) {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        setState(() => FeedPage.posts.insert(0, result));
        await _savePosts();
        _toast('برای نشر عمومی ابتدا از بخش حساب من وارد حساب شو. مطلب فعلاً محلی ذخیره شد.');
      } else {
        try {
          await Supabase.instance.client.from('posts').insert({'owner_id': user.id, 'body': result});
          _toast('مطلب برای همه کاربران ثبت شد.');
        } catch (e) {
          _toast('نشر آنلاین ناموفق بود: $e');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [FeedPage(onCreate: _createPost), const ShortVideoPage(), const MarketPage(), const MessagesPage(), const ProfilePage()];
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [navy, blue]),
            borderRadius: BorderRadius.circular(13)),
            child: const Icon(Icons.public_rounded, color: gold, size: 23)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titles[tab], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ink)),
            const Text('ارتباط مردم، افتخار افغانستان', style: TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.w500)),
          ]),
        ]),
        actions: [
          IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationPage())),
            icon: const Icon(Icons.notifications_none_rounded, size: 25)),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(index: tab, children: pages),
      floatingActionButton: tab == 0 ? FloatingActionButton(
        onPressed: _createPost, backgroundColor: blue, foregroundColor: Colors.white,
        elevation: 3, child: const Icon(Icons.add_rounded, size: 29),
      ) : null,
      bottomNavigationBar: NavigationBar(
        height: 72, backgroundColor: Colors.white, elevation: 12,
        indicatorColor: const Color(0xFFDCEBFA),
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.smart_display_outlined), selectedIcon: Icon(Icons.smart_display_rounded), label: 'ویدئو'),
          NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront_rounded), label: 'بازار'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded), label: 'پیام‌ها'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'پروفایل'),
        ],
      ),
    );
  }
}

class FeedPage extends StatelessWidget {
  final VoidCallback onCreate;
  const FeedPage({super.key, required this.onCreate});
  static final List<String> posts = [
    'به افغانستان من خوش آمدید! اینجا خانه ارتباط مردم افغانستان است. 🇦🇫',
    'با هم برای آگاهی، آموزش و پیشرفت کشور تلاش کنیم.',
  ];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
    children: [
      Container(
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF0D2948), Color(0xFF1769AA), Color(0xFF2786B8)]),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: blue.withValues(alpha: .18), blurRadius: 22, offset: const Offset(0, 10))],
        ),
        child: Stack(children: [
          Positioned(left: -12, bottom: -30, child: Icon(Icons.public_rounded, size: 125, color: Colors.white.withValues(alpha: .07))),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(30)),
              child: const Text('خانه دیجیتالی همه افغان‌ها', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
            const SizedBox(height: 14),
            const Text('یک ملت، یک ارتباط', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, height: 1.3)),
            const SizedBox(height: 5),
            const Text('با هم ببینیم، بیاموزیم و پیشرفت کنیم. 🇦🇫', style: TextStyle(color: Color(0xFFE2F0FF), fontSize: 13)),
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: onCreate, icon: const Icon(Icons.edit_rounded, size: 17),
              label: const Text('اشتراک‌گذاری مطلب'),
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: navy, padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12))),
          ]),
        ]),
      ),
      const SizedBox(height: 19),
      Row(children: [
        const Text('دسترسی سریع', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ink)),
        const Spacer(),
        Text('خدمات افغانستان من', style: TextStyle(fontSize: 11, color: muted)),
      ]),
      const SizedBox(height: 11),
      const Row(children: [
        Expanded(child: QuickTile(icon: Icons.work_outline_rounded, title: 'کاریابی', color: Color(0xFF21866A))),
        SizedBox(width: 9),
        Expanded(child: QuickTile(icon: Icons.school_outlined, title: 'آموزش', color: Color(0xFF8A61C2))),
        SizedBox(width: 9),
        Expanded(child: QuickTile(icon: Icons.shopping_bag_outlined, title: 'خریدوفروش', color: Color(0xFFD08B32))),
        SizedBox(width: 9),
        Expanded(child: QuickTile(icon: Icons.groups_2_outlined, title: 'جامعه', color: blue)),
      ]),
      const SizedBox(height: 21),
      Row(children: [
        const Text('تازه‌ها', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: ink)),
        const Spacer(),
        Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(color: sky, borderRadius: BorderRadius.circular(20)),
          child: const Text('خوراک عمومی', style: TextStyle(color: blue, fontSize: 10, fontWeight: FontWeight.bold))),
      ]),
      const SizedBox(height: 11),
      StreamBuilder<List<Map<String, dynamic>>>(
        stream: Supabase.instance.client.from('posts').stream(primaryKey: ['id']).order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('دریافت مطالب آنلاین ناموفق بود.');
          if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()));
          return Column(children: snapshot.data!.map((row) => PostCard(text: row['body'] as String? ?? '', id: row['id'] as String?)).toList());
        },
      ),
      ...posts.map((p) => PostCard(text: p)),
      const SizedBox(height: 12),
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFFFF8E9), borderRadius: BorderRadius.circular(18)),
        child: const Row(children: [
          Icon(Icons.lightbulb_outline_rounded, color: Color(0xFFB47A16)),
          SizedBox(width: 10),
          Expanded(child: Text('این نسخه فعلاً مطالب را روی همین گوشی نگه می‌دارد. برای ارتباط واقعی همه کاربران، سرور آنلاین باید وصل شود.', style: TextStyle(fontSize: 11, color: Color(0xFF79551A), height: 1.5))),
        ])),
    ],
  );
}

class QuickTile extends StatelessWidget {
  final IconData icon; final String title; final Color color;
  const QuickTile({super.key, required this.icon, required this.title, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 3),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17)),
    child: Column(children: [
      Container(width: 39, height: 39, decoration: BoxDecoration(color: color.withValues(alpha: .11), borderRadius: BorderRadius.circular(13)),
        child: Icon(icon, color: color, size: 21)),
      const SizedBox(height: 7),
      Text(title, style: const TextStyle(fontSize: 10, color: ink, fontWeight: FontWeight.w700)),
    ]),
  );
}

class PostCard extends StatefulWidget {
  final String text;
  final String? id;
  const PostCard({super.key, required this.text, this.id});
  @override
  State<PostCard> createState() => _PostCardState();
}
class _PostCardState extends State<PostCard> {
  bool liked = false;
  Future<void> _report() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null || widget.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('برای گزارش مطلب وارد حساب شو.')));
      return;
    }
    final reason = TextEditingController();
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('گزارش مطلب'),
      content: TextField(controller: reason, maxLines: 3, decoration: const InputDecoration(hintText: 'دلیل گزارش را بنویس')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('لغو')), FilledButton(onPressed: () => Navigator.pop(ctx, reason.text.trim()), child: const Text('ارسال گزارش'))],
    ));
    reason.dispose();
    if (value == null || value.isEmpty) return;
    try {
      await Supabase.instance.client.from('moderation_reports').insert({'reporter_id': user.id, 'target_type': 'post', 'target_id': widget.id, 'reason': value});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('گزارش به مدیر ارسال شد.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ارسال گزارش ناموفق بود: $e')));
    }
  }
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(21)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(15)),
          child: const Icon(Icons.person_rounded, color: Colors.white)),
        const SizedBox(width: 10),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('جامعه افغانستان من', style: TextStyle(fontWeight: FontWeight.w800, color: ink, fontSize: 13)),
          SizedBox(height: 2), Text('اشتراک با جامعه', style: TextStyle(fontSize: 10, color: muted)),
        ])),
        const Icon(Icons.more_horiz_rounded, color: muted),
      ]),
      const SizedBox(height: 14),
      Text(widget.text, style: const TextStyle(fontSize: 14, color: Color(0xFF26384B), height: 1.65)),
      const SizedBox(height: 12),
      const Divider(height: 1, color: Color(0xFFEEF1F4)),
      const SizedBox(height: 5),
      Row(children: [
        TextButton.icon(onPressed: () => setState(() => liked = !liked),
          icon: Icon(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: liked ? Colors.red : muted, size: 19),
          label: Text(liked ? 'پسند شد' : 'پسندیدن', style: const TextStyle(fontSize: 11, color: muted))),
        const Spacer(),
        TextButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نظرها پس از اتصال سرور فعال می‌شوند.'))),
          icon: const Icon(Icons.mode_comment_outlined, size: 18, color: muted), label: const Text('نظر', style: TextStyle(fontSize: 11, color: muted))),
        if (widget.id != null) IconButton(tooltip: 'گزارش مطلب', onPressed: _report, icon: const Icon(Icons.flag_outlined, size: 18, color: muted)),
        IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اشتراک‌گذاری آنلاین در نسخه بعدی فعال می‌شود.'))),
          icon: const Icon(Icons.share_outlined, size: 18, color: muted)),
      ]),
    ]),
  );
}

class EmptyFeaturePage extends StatelessWidget {
  final IconData icon; final String title; final String subtitle; final String note;
  const EmptyFeaturePage({super.key, required this.icon, required this.title, required this.subtitle, required this.note});
  @override
  Widget build(BuildContext context) => Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 104, height: 104, decoration: BoxDecoration(color: sky, borderRadius: BorderRadius.circular(32)),
      child: Icon(icon, size: 51, color: blue)),
    const SizedBox(height: 18),
    Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: ink)),
    const SizedBox(height: 8),
    Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: muted, height: 1.7, fontSize: 13)),
    const SizedBox(height: 18),
    Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFFFF8E9), borderRadius: BorderRadius.circular(16)),
      child: Text(note, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF79551A), fontSize: 11, height: 1.6))),
  ])));
}
