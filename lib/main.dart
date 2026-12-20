import 'package:flutter/material.dart';

void main() => runApp(const AfghanistanManApp());

const navy = Color(0xFF102A43);
const blue = Color(0xFF1769AA);
const gold = Color(0xFFD6A642);
const pale = Color(0xFFF3F6FA);

class AfghanistanManApp extends StatelessWidget {
  const AfghanistanManApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'افغانستان من',
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: blue),
      scaffoldBackgroundColor: pale,
    ),
    home: const HomeShell(),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int selected = 0;
  final pages = const [
    FeedPage(),
    InfoPage(icon: Icons.play_circle_outline, title: 'ویدئوهای کوتاه', subtitle: 'ویدئوهای تازه در این بخش نمایش داده می‌شوند.'),
    InfoPage(icon: Icons.storefront, title: 'بازار افغانستان', subtitle: 'خریدوفروش خانه، موتر، موبایل و کالاها.'),
    InfoPage(icon: Icons.chat_bubble_outline, title: 'پیام‌ها', subtitle: 'گفت‌وگوهای خصوصی و گروهی.'),
    InfoPage(icon: Icons.person_outline, title: 'حساب کاربری', subtitle: 'پروفایل و تنظیمات حساب شما.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: navy,
      foregroundColor: Colors.white,
      title: const Row(children: [
        Icon(Icons.public, color: gold),
        SizedBox(width: 9),
        Text('افغانستان من', style: TextStyle(fontWeight: FontWeight.bold)),
      ]),
      actions: [
        IconButton(
          tooltip: 'اعلان‌ها',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اعلان‌ها پس از اتصال سرور فعال می‌شوند.')),
          ),
          icon: const Icon(Icons.notifications_none),
        ),
      ],
    ),
    body: IndexedStack(index: selected, children: pages),
    bottomNavigationBar: NavigationBar(
      selectedIndex: selected,
      onDestinationSelected: (v) => setState(() => selected = v),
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

class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [navy, blue]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ارتباط مردم، افتخار افغانستان 🇦🇫',
            style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('جایی برای دیدار، آگاهی و همکاری مردم افغانستان.',
            style: TextStyle(color: Colors.white70, fontSize: 13)),
        ]),
      ),
      const SizedBox(height: 16),
      Card(
        elevation: 0,
        child: ListTile(
          leading: const CircleAvatar(backgroundColor: blue, child: Icon(Icons.edit, color: Colors.white)),
          title: const Text('چه چیزی می‌خواهید شریک کنید؟'),
          subtitle: const Text('نوشته، عکس یا ویدئو'),
          trailing: IconButton(
            icon: const Icon(Icons.add_circle, color: blue, size: 30),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('نشر محتوا پس از اتصال حساب کاربری فعال می‌شود.')),
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      const Text('بخش‌های افغانستان من', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      const FeatureTile(icon: Icons.groups_outlined, title: 'جامعه و دوستان', subtitle: 'با مردم افغانستان در ارتباط باشید.'),
      const FeatureTile(icon: Icons.work_outline, title: 'کاریابی و آموزش', subtitle: 'فرصت‌های کاری و آموزشی را پیدا کنید.'),
      const FeatureTile(icon: Icons.campaign_outlined, title: 'آگهی‌ها', subtitle: 'خدمات و آگهی‌های تازه را ببینید.'),
      const SizedBox(height: 12),
      const Center(child: Text('نسخه آغازین پروژه', style: TextStyle(color: Colors.black45))),
    ],
  );
}

class FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const FeatureTile({super.key, required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFE5EEF8),
        child: Icon(icon, color: navy),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class InfoPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const InfoPage({super.key, required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(radius: 38, backgroundColor: const Color(0xFFE0EAF5),
          child: Icon(icon, size: 38, color: navy)),
        const SizedBox(height: 16),
        Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
      ]),
    ),
  );
}
