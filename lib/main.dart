import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/app_data.dart';
import 'screens/adhkar_screen.dart';
import 'screens/duas_screen.dart';
import 'screens/reminders_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stats_screen.dart';

void main() {
  runApp(const TasbihApp());
}

class TasbihApp extends StatefulWidget {
  const TasbihApp({super.key});

  @override
  State<TasbihApp> createState() => _TasbihAppState();
}

class _TasbihAppState extends State<TasbihApp> {
  bool _isDark = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isDark = prefs.getBool('isDark') ?? false);
  }

  Future<void> _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isDark = !_isDark);
    await prefs.setBool('isDark', _isDark);
  }

  @override
  Widget build(BuildContext context) {
    const primaryMaroon = Color(0xFF823329);
    const warmCream = Color(0xFFEADEDA);
    final cairoFamily = GoogleFonts.cairo().fontFamily;

    final lightTheme = ThemeData(
      brightness: Brightness.light,
      fontFamily: cairoFamily,
      scaffoldBackgroundColor: warmCream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryMaroon,
        primary: primaryMaroon,
        surface: const Color(0xFFF7F1EF),
        brightness: Brightness.light,
      ),
      textTheme: GoogleFonts.cairoTextTheme(ThemeData.light().textTheme).apply(
        bodyColor: const Color(0xFF2B110E),
        displayColor: const Color(0xFF2B110E),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: primaryMaroon,
        foregroundColor: warmCream,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: warmCream,
        ),
      ),
    );

    final darkTheme = ThemeData(
      brightness: Brightness.dark,
      fontFamily: cairoFamily,
      scaffoldBackgroundColor: const Color(0xFF1A0B09),
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryMaroon,
        primary: warmCream,
        surface: const Color(0xFF2D1411),
        brightness: Brightness.dark,
      ),
      textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: warmCream,
        displayColor: warmCream,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF2D1411),
        foregroundColor: warmCream,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: warmCream,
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
        child: SplashScreen(
          nextScreen: HomeScreen(isDark: _isDark, onToggleTheme: _toggleTheme),
        ),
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

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  List<String> _tasbihItems = List.from(AppData.tasbihList);
  Map<String, int> _dhikrCounts = {};
  int _totalCount = 0;
  int _todayCount = 0;
  int _streakDays = 1;
  int _dhikrIndex = 0;
  int _target = 33;
  bool _tapAnywhere = false;
  bool _clickSound = true;
  int _selectedPage = 0;

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late AnimationController _pulseController;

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
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final countsStr = prefs.getString('dhikr_counts');
    final customTasbih = prefs.getStringList('custom_tasbih');
    final savedDate = prefs.getString('last_date');
    final today = _todayKey();

    int todayCount = prefs.getInt('todayCount') ?? 0;
    int streak = prefs.getInt('streakDays') ?? 1;
    if (savedDate != null && savedDate != today) {
      todayCount = 0;
      streak++;
    }

    setState(() {
      if (customTasbih != null && customTasbih.isNotEmpty) {
        _tasbihItems = [...AppData.tasbihList, ...customTasbih];
      }
      if (countsStr != null) {
        final Map<String, dynamic> decoded = jsonDecode(countsStr);
        _dhikrCounts = decoded.map((k, v) => MapEntry(k, v as int));
      }
      _totalCount = prefs.getInt('totalCount') ?? 0;
      _todayCount = todayCount;
      _streakDays = streak;
      _dhikrIndex = (prefs.getInt('dhikrIndex') ?? 0) % _tasbihItems.length;
      _target = prefs.getInt('target') ?? 33;
      _tapAnywhere = prefs.getBool('tapAnywhere') ?? false;
      _clickSound = prefs.getBool('clickSound') ?? true;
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
    await prefs.setBool('clickSound', _clickSound);
  }

  Future<void> _addCustomTasbih() async {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('إضافة ذكر للمسبحة',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'اكتب الذكر هنا',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                final text = ctrl.text.trim();
                if (text.isEmpty) return;
                final prefs = await SharedPreferences.getInstance();
                final custom = prefs.getStringList('custom_tasbih') ?? [];
                custom.add(text);
                await prefs.setStringList('custom_tasbih', custom);
                setState(() {
                  _tasbihItems.add(text);
                  _dhikrIndex = _tasbihItems.length - 1;
                });
                _saveData();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }

  String get _currentDhikr => _tasbihItems[_dhikrIndex];
  int get _currentCount => _dhikrCounts[_currentDhikr] ?? 0;

  void _increment() {
    _animController.forward().then((_) => _animController.reverse());
    _pulseController.forward(from: 0);
    if (_clickSound) SystemSound.play(SystemSoundType.click);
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
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              color: const Color(0xFFEADEDA),
            ),
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF823329),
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
    setState(() => _dhikrIndex = (_dhikrIndex + 1) % _tasbihItems.length);
    _saveData();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    const primaryMaroon = Color(0xFF823329);
    const warmCream = Color(0xFFEADEDA);
    const mutedGold = Color(0xFFC59B6D);
    final cardColor =
        isDark ? const Color(0xFF2D1411) : const Color(0xFFF7F1EF);

    final titles = [
      'المسبحة الإلكترونية',
      'أذكار الصباح والمساء',
      'الأدعية وأدعيتي',
      'الإحصائيات',
      'التنبيهات الصوتية',
    ];

    Widget bodyContent;
    if (_selectedPage == 0) {
      bodyContent = _buildTasbihView(
          isDark, cardColor, primaryMaroon, warmCream, mutedGold);
    } else if (_selectedPage == 1) {
      bodyContent = AdhkarScreen(isDark: isDark);
    } else if (_selectedPage == 2) {
      bodyContent = DuasScreen(isDark: isDark);
    } else if (_selectedPage == 3) {
      bodyContent = StatsScreen(
        isDark: isDark,
        todayCount: _todayCount,
        totalCount: _totalCount,
        streakDays: _streakDays,
        dhikrCounts: _dhikrCounts,
      );
    } else {
      bodyContent = RemindersScreen(isDark: isDark);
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
        backgroundColor: isDark ? const Color(0xFF1A0B09) : warmCream,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF823329), Color(0xFF5A211A)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(Icons.mosque, color: mutedGold, size: 38),
                  const SizedBox(height: 8),
                  Text(
                    'المسبحة الإلكترونية',
                    style: GoogleFonts.cairo(
                      color: warmCream,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'اليوم: $_todayCount  •  السلسلة: $_streakDays يوم',
                    style: GoogleFonts.cairo(
                      color: warmCream.withOpacity(0.8),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            _drawerItem(Icons.touch_app, 'المسبحة الإلكترونية', 0, isDark),
            _drawerItem(Icons.wb_sunny_outlined, 'أذكار الصباح والمساء', 1, isDark),
            _drawerItem(Icons.menu_book, 'الأدعية وأدعيتي', 2, isDark),
            _drawerItem(Icons.bar_chart, 'الإحصائيات', 3, isDark),
            _drawerItem(Icons.notifications_active_outlined, 'التنبيهات الصوتية', 4, isDark),
          ],
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: IslamicPatternPainter(
                  color: (isDark ? warmCream : primaryMaroon).withOpacity(0.045),
                ),
              ),
            ),
          ),
          bodyContent,
        ],
      ),
      bottomNavigationBar: _selectedPage < 4
          ? NavigationBar(
              selectedIndex: _selectedPage,
              backgroundColor: cardColor,
              indicatorColor: primaryMaroon.withOpacity(0.22),
              onDestinationSelected: (idx) =>
                  setState(() => _selectedPage = idx),
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.touch_app_outlined),
                    selectedIcon: Icon(Icons.touch_app),
                    label: 'المسبحة'),
                NavigationDestination(
                    icon: Icon(Icons.wb_sunny_outlined),
                    selectedIcon: Icon(Icons.wb_sunny),
                    label: 'الأذكار'),
                NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined),
                    selectedIcon: Icon(Icons.menu_book),
                    label: 'الأدعية'),
                NavigationDestination(
                    icon: Icon(Icons.bar_chart_outlined),
                    selectedIcon: Icon(Icons.bar_chart),
                    label: 'الإحصائيات'),
              ],
            )
          : null,
    );
  }

  Widget _drawerItem(IconData icon, String title, int index, bool isDark) {
    final selected = _selectedPage == index;
    final activeColor =
        isDark ? const Color(0xFFEADEDA) : const Color(0xFF823329);
    return ListTile(
      leading: Icon(icon, color: selected ? activeColor : null),
      title: Text(
        title,
        style: GoogleFonts.cairo(
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          color: selected ? activeColor : null,
        ),
      ),
      selected: selected,
      onTap: () {
        setState(() => _selectedPage = index);
        Navigator.pop(context);
      },
    );
  }

  Widget _buildTasbihView(bool isDark, Color cardColor, Color primaryMaroon,
      Color warmCream, Color mutedGold) {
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'اليوم: $_todayCount  |  الكل: $_totalCount',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: isDark
                        ? warmCream.withOpacity(0.75)
                        : primaryMaroon.withOpacity(0.85),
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
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: mutedGold.withOpacity(0.45)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _currentDhikr,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.cairo(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'إضافة ذكر جديد',
                    icon: Icon(Icons.add_circle_outline, color: mutedGold),
                    onPressed: _addCustomTasbih,
                  ),
                ],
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
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, _) {
                        final v = _pulseController.value;
                        if (v == 0 || v == 1) return const SizedBox.shrink();
                        return Container(
                          width: 210 + (v * 52),
                          height: 210 + (v * 52),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: mutedGold.withOpacity((1 - v) * 0.7),
                              width: 3,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(
                      width: 226,
                      height: 226,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 220),
                        builder: (context, value, _) {
                          return CircularProgressIndicator(
                            value: value,
                            strokeWidth: 9,
                            backgroundColor: isDark
                                ? warmCream.withOpacity(0.15)
                                : primaryMaroon.withOpacity(0.18),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isDark ? mutedGold : primaryMaroon,
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      width: 196,
                      height: 196,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: mutedGold.withOpacity(0.5), width: 1.5),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF823329), Color(0xFF5A211A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$_currentCount',
                        style: GoogleFonts.cairo(
                          fontSize: 50,
                          fontWeight: FontWeight.bold,
                          color: warmCream,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Row(
                  children: [
                    Text('اللمس بالكل', style: GoogleFonts.cairo(fontSize: 13)),
                    Switch(
                      value: _tapAnywhere,
                      activeColor: primaryMaroon,
                      onChanged: (val) {
                        setState(() => _tapAnywhere = val);
                        _saveData();
                      },
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text('صوت النقرة', style: GoogleFonts.cairo(fontSize: 13)),
                    Switch(
                      value: _clickSound,
                      activeColor: primaryMaroon,
                      onChanged: (val) {
                        setState(() => _clickSound = val);
                        _saveData();
                      },
                    ),
                  ],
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
                      backgroundColor: primaryMaroon,
                      foregroundColor: warmCream,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _resetCurrent,
                    icon: const Icon(Icons.refresh),
                    label: const Text('تصفير'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? warmCream : primaryMaroon,
                      side: BorderSide(color: isDark ? warmCream : primaryMaroon),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

class IslamicPatternPainter extends CustomPainter {
  final Color color;
  IslamicPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    const step = 64.0;
    for (double x = 0; x < size.width + step; x += step) {
      for (double y = 0; y < size.height + step; y += step) {
        final rect = Rect.fromCenter(center: Offset(x, y), width: 28, height: 28);
        canvas.drawRect(rect, paint);
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(0.785398);
        canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: 28, height: 28), paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
