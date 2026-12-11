import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/app_data.dart';
import 'screens/adhkar_screen.dart';
import 'screens/duas_screen.dart';
import 'screens/reminders_screen.dart';


void main() {
  runApp(const TasbihApp());
}

class TasbihApp extends StatefulWidget {
  const TasbihApp({super.key});

  @override
  State<TasbihApp> createState() => _TasbihAppState();
}

class _TasbihAppState extends State<TasbihApp> {
  bool _isDark = true;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isDark = prefs.getBool('isDark') ?? true);
  }

  Future<void> _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isDark = !_isDark);
    await prefs.setBool('isDark', _isDark);
  }

  @override
  Widget build(BuildContext context) {
    final lightTheme = ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF059669),
        brightness: Brightness.light,
      ),
      textTheme: GoogleFonts.cairoTextTheme(ThemeData.light().textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF059669),
        foregroundColor: Colors.white,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );

    final darkTheme = ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0F172A),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF10B981),
        brightness: Brightness.dark,
      ),
      textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: const Color(0xFF34D399),
        centerTitle: true,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF34D399),
        ),
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'المسبحة الإلكترونية',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: HomeScreen(isDark: _isDark, onToggleTheme: _toggleTheme),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;

  const HomeScreen({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  Map<String, int> _dhikrCounts = {};
  int _totalCount = 0;
  int _todayCount = 0;
  int _streakDays = 1;
  int _dhikrIndex = 0;
  int _target = 33;
  bool _tapAnywhere = false;
  int _selectedPage = 0;

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final countsStr = prefs.getString('dhikr_counts');
    final savedDate = prefs.getString('last_date');
    final today = _todayKey();

    int todayCount = prefs.getInt('todayCount') ?? 0;
    int streak = prefs.getInt('streakDays') ?? 1;
    if (savedDate != null && savedDate != today) {
      todayCount = 0;
      streak++;
    }

    setState(() {
      if (countsStr != null) {
        final Map<String, dynamic> decoded = jsonDecode(countsStr);
        _dhikrCounts = decoded.map((k, v) => MapEntry(k, v as int));
      }
      _totalCount = prefs.getInt('totalCount') ?? 0;
      _todayCount = todayCount;
      _streakDays = streak;
      _dhikrIndex = prefs.getInt('dhikrIndex') ?? 0;
      _target = prefs.getInt('target') ?? 33;
      _tapAnywhere = prefs.getBool('tapAnywhere') ?? false;
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dhikr_counts', jsonEncode(_dhikrCounts));
    await prefs.setInt('totalCount', _totalCount);
    await prefs.setInt('todayCount', _todayCount);
    await prefs.setInt('streakDays', _streakDays);
    await prefs.setString('last_date', _todayKey());
    await prefs.setInt('dhikrIndex', _dhikrIndex);
    await prefs.setInt('target', _target);
    await prefs.setBool('tapAnywhere', _tapAnywhere);
  }

  String get _currentDhikr => AppData.tasbihList[_dhikrIndex];
  int get _currentCount => _dhikrCounts[_currentDhikr] ?? 0;

  void _increment() {
    _animController.forward().then((_) => _animController.reverse());
    setState(() {
      _dhikrCounts[_currentDhikr] = _currentCount + 1;
      _totalCount++;
      _todayCount++;
    });

    if (_target > 0 && _currentCount > 0 && _currentCount % _target == 0) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'ما شاء الله! أتممت $_target تسبيحة',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF059669),
        ),
      );
    } else {
      HapticFeedback.lightImpact();
    }
    _saveData();
  }

  void _resetCurrent() {
    setState(() => _dhikrCounts[_currentDhikr] = 0);
    _saveData();
  }

  void _nextDhikr() {
    setState(() => _dhikrIndex = (_dhikrIndex + 1) % AppData.tasbihList.length);
    _saveData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final titles = [
      'المسبحة الإلكترونية',
      'أذكار الصباح والمساء',
      'الأدعية وأدعيتي',
      'التنبيهات الصوتية',
    ];

    Widget bodyContent;
    if (_selectedPage == 0) {
      bodyContent = _buildTasbihView(isDark, cardColor);
    } else if (_selectedPage == 1) {
      bodyContent = AdhkarScreen(isDark: isDark);
    } else if (_selectedPage == 2) {
      bodyContent = DuasScreen(isDark: isDark);
          } else {
      bodyContent = RemindersScreen(isDark: isDark);
    } else {
      bodyContent = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'سنضيف التنبيهات الصوتية بالصلاة على النبي ﷺ في الخطوة التالية!',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(fontSize: 18),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedPage]),
        actions: [
          IconButton(
            tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF059669), Color(0xFF0F766E)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(Icons.mosque, color: Colors.white, size: 38),
                  const SizedBox(height: 8),
                  Text(
                    'المسبحة الإلكترونية',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'اليوم: $_todayCount  •  السلسلة: $_streakDays يوم',
                    style: GoogleFonts.cairo(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            _drawerItem(Icons.touch_app, 'المسبحة الإلكترونية', 0),
            _drawerItem(Icons.wb_sunny_outlined, 'أذكار الصباح والمساء', 1),
            _drawerItem(Icons.menu_book, 'الأدعية وأدعيتي', 2),
            _drawerItem(Icons.notifications_active_outlined, 'التنبيهات الصوتية', 3),
          ],
        ),
      ),
      body: bodyContent,
    );
  }

  Widget _drawerItem(IconData icon, String title, int index) {
    final selected = _selectedPage == index;
    return ListTile(
      leading: Icon(icon, color: selected ? const Color(0xFF10B981) : null),
      title: Text(
        title,
        style: GoogleFonts.cairo(
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          color: selected ? const Color(0xFF10B981) : null,
        ),
      ),
      selected: selected,
      onTap: () {
        setState(() => _selectedPage = index);
        Navigator.pop(context);
      },
    );
  }

  Widget _buildTasbihView(bool isDark, Color cardColor) {
    final double progress = _target > 0
        ? ((_currentCount % _target == 0 && _currentCount > 0)
                ? _target
                : _currentCount % _target) /
            _target
        : 1.0;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _tapAnywhere ? _increment : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'اليوم: $_todayCount  |  الكل: $_totalCount',
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
                DropdownButton<int>(
                  value: _target,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 33, child: Text('الهدف: 33')),
                    DropdownMenuItem(value: 100, child: Text('الهدف: 100')),
                    DropdownMenuItem(value: 0, child: Text('مفتوح')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _target = val);
                      _saveData();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.25 : 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                _currentDhikr,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Spacer(),
            ScaleTransition(
              scale: _scaleAnimation,
              child: GestureDetector(
                onTap: _increment,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 240,
                      height: 240,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 220),
                        builder: (context, value, _) {
                          return CircularProgressIndicator(
                            value: value,
                            strokeWidth: 10,
                            backgroundColor:
                                isDark ? Colors.white12 : Colors.black12,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF10B981),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      width: 210,
                      height: 210,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFF059669), Color(0xFF047857)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$_currentCount',
                        style: GoogleFonts.cairo(
                          fontSize: 54,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'اللمس في أي مكان',
                  style: GoogleFonts.cairo(fontSize: 14),
                ),
                Switch(
                  value: _tapAnywhere,
                  activeColor: const Color(0xFF10B981),
                  onChanged: (val) {
                    setState(() => _tapAnywhere = val);
                    _saveData();
                  },
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _nextDhikr,
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('تغيير الذكر'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _resetCurrent,
                    icon: const Icon(Icons.refresh),
                    label: const Text('تصفير'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF991B1B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
