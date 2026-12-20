import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AfghanistanManApp());
}

const navy = Color(0xFF102A43);
const blue = Color(0xFF1769AA);
const gold = Color(0xFFD6A642);
const canvas = Color(0xFFF4F7FB);

class AfghanistanManApp extends StatelessWidget {
  const AfghanistanManApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'افغانستان من',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: blue),
      scaffoldBackgroundColor: canvas,
      appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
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
  bool postsLoaded = false;
  final List<String> titles = ['افغانستان من', 'ویدئوهای کوتاه', 'بازار افغانستان', 'پیام‌ها', 'حساب کاربری'];

  @override
  void initState() {
    super.initState();
    _loadSavedPosts();
  }

  Future<void> _loadSavedPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('afghanistan_man_posts');
    if (!mounted) return;
    if (saved != null) {
      setState(() {
        FeedPage.posts
          ..clear()
          ..addAll(saved);
      });
    }
    setState(() => postsLoaded = true);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedPage(onCreate: _createPost),
      const ShortVideoPage(),
      const MarketPage(),
      const MessagesPage(),
      const ProfilePage(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Icon(Icons.public, color: gold),
          const SizedBox(width: 9),
          Text(titles[tab], style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
        actions: [
          IconButton(
            tooltip: 'اعلان‌ها',
            onPressed: () => _message('اعلان‌ها پس از اتصال سرور فعال می‌شوند.'),
            icon: const Icon(Icons.notifications_none),
          ),
        ],
      ),
      body: IndexedStack(index: tab, children: pages),
      floatingActionButton: tab == 0 ? FloatingActionButton(
        backgroundColor: blue, foregroundColor: Colors.white,
        onPressed: _createPost, child: const Icon(Icons.add),
      ) : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.play_circle_outline), label: 'ویدئو'),
          NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'بازار'),
          NavigationDestination(icon: Icon(Icons.forum_outlined), label: 'پیام‌ها'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'پروفایل'),
        ],
      ),
    );
  }

  void _message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));

  Future<void> _createPost() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('نشر مطلب تازه'),
        content: TextField(
          controller: controller, maxLines: 4,
          decoration: const InputDecoration(hintText: 'چی می‌خواهید با مردم شریک کنید؟'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('لغو')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('نشر')),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty && mounted) {
      setState(() => FeedPage.posts.insert(0, result));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('afghanistan_man_posts', FeedPage.posts);
      _message('مطلب در گوشی ذخیره شد و پس از بازکردن دوباره برنامه باقی می‌ماند. برای نمایش به دیگران هنوز سرور لازم است.');
    }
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
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [navy, blue]),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ارتباط مردم، افتخار افغانستان 🇦🇫',
            style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('جایی برای دیدار، آگاهی و همکاری مردم افغانستان.',
            style: TextStyle(color: Colors.white70)),
        ]),
      ),
      const SizedBox(height: 14),
      Card(elevation: 0, child: ListTile(
        leading: const CircleAvatar(backgroundColor: blue, child: Icon(Icons.edit, color: Colors.white)),
        title: const Text('چه چیزی می‌خواهید شریک کنید؟'),
        subtitle: const Text('نوشته، عکس یا ویدئو'),
        trailing: IconButton(onPressed: onCreate, icon: const Icon(Icons.add_circle, color: blue, size: 30)),
        onTap: onCreate,
      )),
      const SizedBox(height: 16),
      const Text('تازه‌ها', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ...posts.map((p) => PostCard(text: p)),
      const SizedBox(height: 14),
      const Text('خدمات افغانستان من', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const FeatureTile(icon: Icons.work_outline, title: 'کاریابی و آموزش', subtitle: 'فرصت‌های کاری و آموزشی'),
      const FeatureTile(icon: Icons.campaign_outlined, title: 'آگهی‌ها', subtitle: 'خدمات و آگهی‌های تازه'),
    ],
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
  Widget build(BuildContext context) => Card(
    elevation: 0, margin: const EdgeInsets.only(bottom: 10),
    child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(children: [
          CircleAvatar(backgroundColor: Color(0xFFE2ECF7), child: Icon(Icons.person, color: navy)),
          SizedBox(width: 9),
          Expanded(child: Text('کاربر افغانستان من', style: TextStyle(fontWeight: FontWeight.bold))),
          Text('تازه', style: TextStyle(color: Colors.black45, fontSize: 12)),
        ]),
        const SizedBox(height: 12),
        Text(widget.text),
        const Divider(height: 22),
        Row(children: [
          TextButton.icon(
            onPressed: () => setState(() => liked = !liked),
            icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? Colors.red : blue),
            label: Text(liked ? 'پسند شد' : 'پسندیدن'),
          ),
          const Spacer(),
          TextButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('نظرها پس از اتصال سرور فعال می‌شوند.'))),
            icon: const Icon(Icons.mode_comment_outlined), label: const Text('نظر')),
          IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اشتراک‌گذاری عمومی در نسخه بعدی فعال می‌شود.'))),
            icon: const Icon(Icons.share_outlined)),
        ]),
      ],
    )),
  );
}

class FeatureTile extends StatelessWidget {
  final IconData icon; final String title; final String subtitle;
  const FeatureTile({super.key, required this.icon, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0, margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFE5EEF8), child: Icon(icon, color: navy)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_left),
    ),
  );
}

class ShortVideoPage extends StatelessWidget {
  const ShortVideoPage({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Padding(
    padding: EdgeInsets.all(28),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.video_library_outlined, size: 64, color: blue),
      SizedBox(height: 14),
      Text('ویدئوهای کوتاه', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      SizedBox(height: 8),
      Text('بخش نمایش و نشر ویدئو آماده طراحی است. برای بارگذاری و پخش آنلاین باید فضای ذخیره‌سازی و سرور وصل شود.', textAlign: TextAlign.center),
    ]),
  ));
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
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(14), children: [
    const Text('بازار خریدوفروش افغانستان', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'جست‌وجوی کالا یا خدمات')),
    const SizedBox(height: 12),
    Wrap(spacing: 7, children: categories.map((c) => ChoiceChip(
      label: Text(c), selected: category == c, onSelected: (_) => setState(() => category = c),
    )).toList()),
    const SizedBox(height: 16),
    const Center(child: Icon(Icons.store_mall_directory_outlined, size: 58, color: blue)),
    const SizedBox(height: 8),
    const Center(child: Text('آگهی‌های بازار پس از اتصال پایگاه داده نمایش داده می‌شوند.')),
    const SizedBox(height: 12),
    FilledButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ثبت آگهی پس از ایجاد حساب و اتصال سرور فعال می‌شود.'))),
      icon: const Icon(Icons.add), label: const Text('ثبت آگهی تازه')),
  ]);
}

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(14), children: [
    const Text('گفت‌وگوها', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    const Center(child: Icon(Icons.forum_outlined, size: 58, color: blue)),
    const SizedBox(height: 10),
    const Center(child: Text('هنوز گفت‌وگویی وجود ندارد.')),
    const SizedBox(height: 12),
    const Text('پیام خصوصی، گروه، پیام صوتی و تماس صوتی/تصویری در مرحله اتصال سرور و آزمایش قرار می‌گیرند.', textAlign: TextAlign.center),
  ]);
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const SizedBox(height: 18),
    const CircleAvatar(radius: 42, backgroundColor: Color(0xFFE0EAF5), child: Icon(Icons.person, size: 48, color: navy)),
    const SizedBox(height: 12),
    const Center(child: Text('حساب کاربری', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold))),
    const SizedBox(height: 20),
    const FeatureTile(icon: Icons.login, title: 'ورود و ثبت‌نام', subtitle: 'اتصال ورود با شماره و ایمیل در مرحله بعد'),
    const FeatureTile(icon: Icons.settings_outlined, title: 'تنظیمات', subtitle: 'زبان، امنیت و حریم خصوصی'),
    const FeatureTile(icon: Icons.admin_panel_settings_outlined, title: 'مدیریت', subtitle: 'پنل مدیر پس از راه‌اندازی سرور'),
    const FeatureTile(icon: Icons.info_outline, title: 'درباره افغانستان من', subtitle: 'ارتباط مردم، افتخار افغانستان 🇦🇫'),
  ]);
}
