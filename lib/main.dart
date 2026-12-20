import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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

  @override
  void initState() { super.initState(); _loadSavedPosts(); }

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
      setState(() => FeedPage.posts.insert(0, result));
      await _savePosts();
      _toast('مطلب در همین گوشی ذخیره شد؛ نشر عمومی پس از اتصال سرور فعال می‌شود.');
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
          IconButton(onPressed: () => _toast('اعلان‌ها پس از اتصال سرویس آنلاین فعال می‌شوند.'),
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
  const PostCard({super.key, required this.text});
  @override
  State<PostCard> createState() => _PostCardState();
}
class _PostCardState extends State<PostCard> {
  bool liked = false;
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
        IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اشتراک‌گذاری آنلاین در نسخه بعدی فعال می‌شود.'))),
          icon: const Icon(Icons.share_outlined, size: 18, color: muted)),
      ]),
    ]),
  );
}

class ShortVideoPage extends StatelessWidget {
  const ShortVideoPage({super.key});
  @override
  Widget build(BuildContext context) => EmptyFeaturePage(
    icon: Icons.play_circle_outline_rounded, title: 'ویدئوهای کوتاه',
    subtitle: 'ویدئوهای جذاب، آموزشی و دیدنی از سراسر افغانستان در این بخش قرار می‌گیرند.',
    note: 'برای بارگذاری و پخش ویدئو، فضای ذخیره‌سازی ابری و سرویس پخش باید وصل شود.',
  );
}

class MarketPage extends StatefulWidget {
  const MarketPage({super.key});
  @override
  State<MarketPage> createState() => _MarketPageState();
}
class _MarketPageState extends State<MarketPage> {
  String category = 'همه';
  final categories = ['همه', 'موتر', 'خانه', 'موبایل', 'لباس', 'دیگر'];
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(23)),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.storefront_rounded, color: gold, size: 30),
        SizedBox(height: 10),
        Text('بازار افغانستان', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900)),
        SizedBox(height: 5),
        Text('خریدوفروش آسان در میان مردم', style: TextStyle(color: Colors.white70, fontSize: 12)),
      ])),
    const SizedBox(height: 16),
    TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'جست‌وجوی کالا یا خدمات')),
    const SizedBox(height: 14),
    const Text('دسته‌بندی‌ها', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: ink)),
    const SizedBox(height: 9),
    Wrap(spacing: 7, runSpacing: 7, children: categories.map((c) => ChoiceChip(
      label: Text(c), selected: category == c, onSelected: (_) => setState(() => category = c),
      selectedColor: const Color(0xFFDCEBFA), backgroundColor: Colors.white,
      labelStyle: TextStyle(color: category == c ? blue : ink, fontWeight: FontWeight.w600),
      side: BorderSide.none,
    )).toList()),
    const SizedBox(height: 28),
    const Icon(Icons.inventory_2_outlined, size: 55, color: Color(0xFF9BB2C9)),
    const SizedBox(height: 10),
    const Center(child: Text('هنوز آگهی‌ای ثبت نشده است', style: TextStyle(fontWeight: FontWeight.w800, color: ink))),
    const SizedBox(height: 5),
    const Center(child: Text('با اتصال سرور، آگهی‌های کاربران اینجا نمایش داده می‌شود.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12))),
    const SizedBox(height: 18),
    FilledButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ثبت آگهی پس از راه‌اندازی حساب و سرور فعال می‌شود.'))),
      icon: const Icon(Icons.add_rounded), label: const Text('ثبت آگهی تازه'),
      style: FilledButton.styleFrom(backgroundColor: blue, minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
  ]);
}

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});
  @override
  Widget build(BuildContext context) => const EmptyFeaturePage(
    icon: Icons.forum_outlined, title: 'پیام‌های شما',
    subtitle: 'گفت‌وگو با دوستان، خانواده و گروه‌های افغانستانی در یک جای امن.',
    note: 'پیام خصوصی، گروه، پیام صوتی و تماس صوتی و تصویری پس از اتصال سرور و سرویس تماس فعال می‌شود.',
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.symmetric(vertical: 25), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy, blue]), borderRadius: BorderRadius.circular(24)),
      child: const Column(children: [
        CircleAvatar(radius: 37, backgroundColor: Colors.white24, child: Icon(Icons.person_rounded, size: 42, color: Colors.white)),
        SizedBox(height: 11),
        Text('حساب کاربری', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
        SizedBox(height: 4),
        Text('به جامعه افغانستان من خوش آمدید', style: TextStyle(color: Colors.white70, fontSize: 11)),
      ])),
    const SizedBox(height: 16),
    const ProfileOption(icon: Icons.login_rounded, title: 'ورود و ثبت‌نام', subtitle: 'ورود با شماره موبایل یا ایمیل'),
    const ProfileOption(icon: Icons.language_rounded, title: 'زبان برنامه', subtitle: 'دری، پشتو و انگلیسی'),
    const ProfileOption(icon: Icons.shield_outlined, title: 'امنیت و حریم خصوصی', subtitle: 'تنظیمات امنیت حساب'),
    const ProfileOption(icon: Icons.admin_panel_settings_outlined, title: 'مرکز مدیریت', subtitle: 'مدیریت کاربران و محتوا'),
    const ProfileOption(icon: Icons.info_outline_rounded, title: 'درباره برنامه', subtitle: 'ارتباط مردم، افتخار افغانستان 🇦🇫'),
  ]);
}

class ProfileOption extends StatelessWidget {
  final IconData icon; final String title; final String subtitle;
  const ProfileOption({super.key, required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17)),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(width: 41, height: 41, decoration: BoxDecoration(color: sky, borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: blue)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: ink, fontSize: 13)),
      subtitle: Text(subtitle, style: const TextStyle(color: muted, fontSize: 10)),
      trailing: const Icon(Icons.chevron_left_rounded, color: muted),
    ),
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
