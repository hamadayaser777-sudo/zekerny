import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:adhan/adhan.dart';
import 'package:intl/intl.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() => runApp(const ZekernyApp());

const green = Color(0xFF064B36);
const gold = Color(0xFFD8A83E);
const cream = Color(0xFFFFF8E9);

final FlutterLocalNotificationsPlugin notifications =
    FlutterLocalNotificationsPlugin();

Future<void> setupHourlyReminder() async {
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const settings = InitializationSettings(android: android);
  await notifications.initialize(settings);

  final androidPlugin = notifications.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  final granted = await androidPlugin?.requestNotificationsPermission();

  if (granted == false) return;

  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'hourly_salat_channel',
      'تذكير الصلاة على النبي',
      channelDescription: 'تذكير كل ساعة بالصلاة على النبي ﷺ',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    ),
  );

  await notifications.periodicallyShow(
    1001,
    'ذكرني ❤️',
    'لا تنسَ الصلاة على النبي ﷺ',
    RepeatInterval.hourly,
    details,
  );
}

class ZekernyApp extends StatelessWidget {
  const ZekernyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ذكرني',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'sans-serif',
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        appBarTheme: const AppBarTheme(
          backgroundColor: green,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class PrayerItem {
  final String name;
  final DateTime time;
  const PrayerItem(this.name, this.time);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int count = 0;
  bool loading = true;
  String locationLabel = 'جارٍ تحديد موقعك...';
  String? error;
  List<PrayerItem> prayers = [];
  String dailyDhikr = 'ألا بذكر الله تطمئن القلوب';

  final List<String> adhkar = const [
    'سبحان الله وبحمده',
    'أستغفر الله العظيم وأتوب إليه',
    'اللهم صلِّ وسلم على نبينا محمد',
    'لا إله إلا الله وحده لا شريك له',
    'سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر',
  ];

  @override
  void initState() {
    super.initState();
    _loadPrayerTimes();
    setupHourlyReminder();
  }

  Future<void> _loadPrayerTimes() async {
    setState(() { loading = true; error = null; });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('فعّل خدمة الموقع من إعدادات الهاتف.');
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('اسمح لتطبيق ذكرني بالوصول إلى الموقع لحساب المواقيت.');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );

      final coords = Coordinates(pos.latitude, pos.longitude);
      final params = CalculationMethod.egyptian.getParameters();
      params.madhab = Madhab.shafi;
      final now = DateTime.now();
      final times = PrayerTimes(coords, DateComponents.from(now), params);

      if (!mounted) return;
      setState(() {
        locationLabel = 'موقعك الحالي';
        prayers = [
          PrayerItem('الفجر', times.fajr.toLocal()),
          PrayerItem('الشروق', times.sunrise.toLocal()),
          PrayerItem('الظهر', times.dhuhr.toLocal()),
          PrayerItem('العصر', times.asr.toLocal()),
          PrayerItem('المغرب', times.maghrib.toLocal()),
          PrayerItem('العشاء', times.isha.toLocal()),
        ];
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        locationLabel = 'تعذر تحديد الموقع';
        loading = false;
      });
    }
  }

  String _time(DateTime time) => DateFormat('hh:mm a').format(time);

  void _nextDhikr() {
    setState(() {
      dailyDhikr = adhkar[(adhkar.indexOf(dailyDhikr) + 1) % adhkar.length];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ذكرني', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'تحديث مواقيت الصلاة',
            onPressed: _loadPrayerTimes,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadPrayerTimes,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: green,
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFF063D2D), Color(0xFF0C6749)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Column(
                children: [
                  const Icon(Icons.nightlight_round, color: gold, size: 36),
                  const SizedBox(height: 8),
                  const Text('السلام عليكم', style: TextStyle(color: Colors.white70, fontSize: 17)),
                  const SizedBox(height: 12),
                  Text(dailyDhikr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: _nextDhikr,
                    style: OutlinedButton.styleFrom(foregroundColor: gold, side: const BorderSide(color: gold)),
                    child: const Text('ذكر آخر'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _sectionTitle('مواقيت الصلاة', Icons.access_time),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, color: green),
                        const SizedBox(width: 6),
                        Expanded(child: Text(locationLabel, style: const TextStyle(fontWeight: FontWeight.w600))),
                        TextButton(onPressed: _loadPrayerTimes, child: const Text('تحديث')),
                      ],
                    ),
                    if (loading) const Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(color: green),
                    ) else if (error != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(children: [
                          Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                          TextButton(onPressed: _loadPrayerTimes, child: const Text('إعادة المحاولة')),
                        ]),
                      )
                    else
                      ...prayers.map((p) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.mosque_outlined, color: green),
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: Text(_time(p.time), style: const TextStyle(color: green, fontWeight: FontWeight.bold)),
                      )),
                    const Text('طريقة الحساب: الهيئة المصرية العامة للمساحة',
                      style: TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            _sectionTitle('صلِّ على النبي ﷺ', Icons.favorite),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F1E9),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD4E3D6)),
              ),
              child: Column(
                children: [
                  Text('$count', style: const TextStyle(fontSize: 42, color: green, fontWeight: FontWeight.bold)),
                  const Text('اللهم صلِّ وسلم على نبينا محمد', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: green),
                        onPressed: () => setState(() => count++),
                        icon: const Icon(Icons.touch_app),
                        label: const Text('تسبيح'),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        tooltip: 'إعادة العداد',
                        onPressed: () => setState(() => count = 0),
                        icon: const Icon(Icons.refresh, color: green),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'سيصلك تذكير كل ساعة بالصلاة على النبي ﷺ بعد السماح بالإشعارات.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
            const SizedBox(height: 18),
            _sectionTitle('أقسام ذكرني', Icons.auto_awesome),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.4,
              children: const [
                _FeatureTile(icon: Icons.menu_book, label: 'الأدعية'),
                _FeatureTile(icon: Icons.wb_sunny_outlined, label: 'أذكار الصباح'),
                _FeatureTile(icon: Icons.nights_stay_outlined, label: 'أذكار المساء'),
                _FeatureTile(icon: Icons.notifications_active_outlined, label: 'تذكيراتي'),
              ],
            ),
            const SizedBox(height: 20),
            const Text('الإصدار الأول التجريبي – المزيد من المميزات قريبًا',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Icon(icon, color: gold),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: green)),
    ]),
  );
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FeatureTile({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: green),
      const SizedBox(width: 8),
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    ]),
  );
}
