import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_data.dart';
import 'screens/adhkar_screen.dart';
import 'screens/duas_screen.dart';
import 'screens/prayer_qibla_screen.dart';
import 'screens/quran_screen.dart';
import 'screens/reminders_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stats_screen.dart';
import 'widgets/share_card_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
    if (!mounted) return;
    setState(() {
      _isDark = prefs.getBool('is_dark') ?? false;
    });
  }

  Future<void> _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isDark = !_isDark);
    await prefs.setBool('is_dark', _isDark);
  }

  @override
  Widget build(BuildContext context) {
    const primaryMaroon = Color(0xFF823329);
    const darkModeMaroon = Color(0xFFA84A3E);
    const creamBg = Color(0xFFEADEDA);
    const goldAccent = Color(0xFFC59B6D);
    const lightText = Color(0xFF2B120F);
    const darkText = Color(0xFFF5ECE9);
    const cairoFontFamily = 'Cairo';

    final appBarShape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
      side: BorderSide(color: goldAccent.withOpacity(0.45), width: 1.0),
    );

    final lightTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: cairoFontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryMaroon,
        primary: primaryMaroon,
        onPrimary: Colors.white,
        secondary: goldAccent,
        surface: Colors.white,
        onSurface: lightText,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: creamBg,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2.5,
        shadowColor: primaryMaroon.withOpacity(0.14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: goldAccent.withOpacity(0.25), width: 1.1),
        ),
      ),
      textTheme: ThemeData.light().textTheme.apply(
            fontFamily: cairoFontFamily,
            bodyColor: lightText,
            displayColor: lightText,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: primaryMaroon,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 3,
        shape: appBarShape,
        titleTextStyle: const TextStyle(
          fontFamily: cairoFontFamily,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFFF7F1EF),
        indicatorColor: primaryMaroon.withOpacity(0.15),
        height: 68,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(
            fontFamily: cairoFontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: lightText,
          ),
        ),
      ),
    );

    final darkTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: cairoFontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryMaroon,
        primary: darkModeMaroon,
        onPrimary: Colors.white,
        secondary: goldAccent,
        surface: const Color(0xFF2D1411),
        onSurface: darkText,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF1A0A08),
      cardTheme: CardThemeData(
        color: const Color(0xFF2D1411),
        elevation: 2.5,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: goldAccent.withOpacity(0.25), width: 1.1),
        ),
      ),
      textTheme: ThemeData.dark().textTheme.apply(
            fontFamily: cairoFontFamily,
            bodyColor: darkText,
            displayColor: darkText,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF2D1411),
        foregroundColor: darkText,
        centerTitle: true,
        elevation: 3,
        shape: appBarShape,
        titleTextStyle: const TextStyle(
          fontFamily: cairoFontFamily,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: darkText,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF230E0C),
        indicatorColor: goldAccent.withOpacity(0.25),
        height: 68,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(
            fontFamily: cairoFontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: darkText,
          ),
        ),
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'المسبحة والأذكار',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: SplashScreen(
        nextScreen: HomeScreen(
          isDark: _isDark,
          onToggleTheme: _toggleTheme,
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

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  int _selectedPage = 0;
  late List<dynamic> _dhikrs;
  int _currentDhikrIndex = 0;
  Map<String, int> _dhikrCounts = {};
  int _todayCount = 0;
  int _totalCount = 0;
  int _streak = 1;
  int _target = 33;
  bool _tapAnywhere = false;
  bool _soundEnabled = true;

  int _dailyCardIndex = 0;
  late final PageController _dailyCardController;
  late final AnimationController _pulseController;
  late final quran.RandomVerse _dailyVerse;

  final List<String> _titles = const [
    'المسبحة',
    'الأذكار',
    'الأدعية',
    'القرآن الكريم',
    'الصلاة والقبلة',
    'الإحصائيات',
    'التنبيهات الصوتية',
  ];

  @override
  void initState() {
    super.initState();
    _dhikrs = AppData.defaultDhikrs.map((e) => Map.from(e)).toList();
    _dailyVerse = quran.RandomVerse();
    _dailyCardController = PageController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _loadData();
  }

  @override
  void dispose() {
    _dailyCardController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCustom = prefs.getString('custom_dhikrs');
    if (savedCustom != null) {
      final list = jsonDecode(savedCustom) as List<dynamic>;
      for (final item in list) {
        _dhikrs.add(Map.from(item as Map));
      }
    }

    final countsJson = prefs.getString('dhikr_counts');
    if (countsJson != null) {
      final map = jsonDecode(countsJson) as Map<String, dynamic>;
      _dhikrCounts = map.map((k, v) => MapEntry(k, v as int));
    }

    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final lastDate = prefs.getString('last_active_date');
    int savedToday = prefs.getInt('today_count') ?? 0;
    int savedStreak = prefs.getInt('streak') ?? 1;

    if (lastDate != null && lastDate != todayStr) {
      final diff = DateTime.parse(todayStr)
          .difference(DateTime.parse(lastDate))
          .inDays;
      savedStreak = diff == 1 ? savedStreak + 1 : 1;
      savedToday = 0;
      await prefs.setInt('today_count', 0);
      await prefs.setInt('streak', savedStreak);
    }
    await prefs.setString('last_active_date', todayStr);

    if (!mounted) return;
    setState(() {
      _currentDhikrIndex = prefs.getInt('current_dhikr_idx') ?? 0;
      if (_currentDhikrIndex >= _dhikrs.length) _currentDhikrIndex = 0;
      _todayCount = savedToday;
      _totalCount = prefs.getInt('total_count') ?? 0;
      _streak = savedStreak;
      _target = (_dhikrs[_currentDhikrIndex]['target'] as int?) ?? 33;
      _tapAnywhere = prefs.getBool('tap_anywhere') ?? false;
      _soundEnabled = prefs.getBool('sound_enabled') ?? true;
    });
  }

  Future<void> _saveCounts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dhikr_counts', jsonEncode(_dhikrCounts));
    await prefs.setInt('today_count', _todayCount);
    await prefs.setInt('total_count', _totalCount);
    await prefs.setInt('current_dhikr_idx', _currentDhikrIndex);
  }

  void _incrementCount() {
    HapticFeedback.lightImpact();
    if (_soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    _pulseController.forward(from: 0.0);
    final text = _dhikrs[_currentDhikrIndex]['text'] as String;
    setState(() {
      _dhikrCounts[text] = (_dhikrCounts[text] ?? 0) + 1;
      _todayCount++;
      _totalCount++;
    });
    _saveCounts();
  }

  void _resetCurrentCount() {
    final text = _dhikrs[_currentDhikrIndex]['text'] as String;
    setState(() {
      _dhikrCounts[text] = 0;
    });
    _saveCounts();
  }

  void _showDhikrPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'اختر الذكر',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _dhikrs.length,
                  itemBuilder: (_, idx) {
                    final item = _dhikrs[idx];
                    final isSelected = idx == _currentDhikrIndex;
                    return ListTile(
                      leading: Icon(
                        isSelected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: const Color(0xFFC59B6D),
                      ),
                      title: Text(item['text'] as String),
                      trailing: Text('${_dhikrCounts[item['text']] ?? 0}'),
                      onTap: () {
                        setState(() {
                          _currentDhikrIndex = idx;
                          _target = (item['target'] as int?) ?? 33;
                        });
                        _saveCounts();
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add_circle, color: Color(0xFFC59B6D)),
                title: const Text('إضافة ذكر جديد'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAddDhikrDialog();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddDhikrDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة ذكر مخصص'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'اكتب الذكر هنا...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              final newDhikr = {'text': text, 'target': 33};
              setState(() {
                _dhikrs.add(newDhikr);
                _currentDhikrIndex = _dhikrs.length - 1;
                _target = 33;
              });
              final prefs = await SharedPreferences.getInstance();
              final customOnly =
                  _dhikrs.skip(AppData.defaultDhikrs.length).toList();
              await prefs.setString('custom_dhikrs', jsonEncode(customOnly));
              await _saveCounts();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  Widget _buildDailySwipeCard(Color cardColor) {
    final dayIndex =
        DateTime.now().difference(DateTime(2026, 1, 1)).inDays.abs();
    final dailyDua = AppData.defaultDuas[dayIndex % AppData.defaultDuas.length];
    const goldColor = Color(0xFFC59B6D);

    return Card(
      color: cardColor,
      child: Column(
        children: [
          SizedBox(
            height: 76,
            child: PageView(
              controller: _dailyCardController,
              onPageChanged: (idx) => setState(() => _dailyCardIndex = idx),
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: goldColor, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'آية اليوم • سورة ${quran.getSurahNameArabic(_dailyVerse.surahNumber)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: goldColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _dailyVerse.verse,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.amiriQuran(fontSize: 14.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.share, size: 19),
                        onPressed: () => ShareCardSheet.show(
                          context,
                          title:
                              'آية اليوم • سورة ${quran.getSurahNameArabic(_dailyVerse.surahNumber)}',
                          body: _dailyVerse.verse,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.volunteer_activism,
                          color: goldColor, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'دعاء اليوم • ${dailyDua.title}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: goldColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              dailyDua.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.share, size: 19),
                        onPressed: () => ShareCardSheet.show(
                          context,
                          title: dailyDua.title,
                          body: dailyDua.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(2, (i) {
                final active = _dailyCardIndex == i;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 18 : 6,
                  height: 5,
                  decoration: BoxDecoration(
                    color: active ? goldColor : goldColor.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTasbihBody() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final cardColor = isDark ? const Color(0xFF2D1411) : Colors.white;
    const goldColor = Color(0xFFC59B6D);
    final currentText = _dhikrs[_currentDhikrIndex]['text'] as String;
    final currentCount = _dhikrCounts[currentText] ?? 0;
    final stepCount = _target > 0 ? (currentCount % _target) : currentCount;
    final progress = _target > 0 ? stepCount / _target : 1.0;

    final content = LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    _buildDailySwipeCard(cardColor),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _showDhikrPicker,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF8E392E), Color(0xFF5A1D16)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: goldColor.withOpacity(0.6),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    currentText,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.keyboard_arrow_down,
                                    color: Colors.white70),
                              ],
                            ),
                            if (_target > 0) ...[
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 4,
                                  backgroundColor: Colors.white24,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                      goldColor),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [33, 100, 0].map((val) {
                        final selected = _target == val;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: ChoiceChip(
                            label: Text(
                              val == 0 ? 'مفتوح' : '$val',
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : (isDark
                                        ? const Color(0xFFF5ECE9)
                                        : const Color(0xFF2B120F)),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            selectedColor: primaryColor,
                            selected: selected,
                            onSelected: (_) => setState(() => _target = val),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: GestureDetector(
                    onTap: _incrementCount,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (_, __) {
                            final scale = 1.0 + (_pulseController.value * 0.22);
                            final opacity =
                                (1.0 - _pulseController.value).clamp(0.0, 1.0);
                            return Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: goldColor.withOpacity(opacity * 0.7),
                                    width: 3,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        SizedBox(
                          width: 215,
                          height: 215,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 8,
                            backgroundColor: goldColor.withOpacity(0.18),
                            valueColor:
                                const AlwaysStoppedAnimation<Color>(goldColor),
                          ),
                        ),
                        Container(
                          width: 192,
                          height: 192,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: goldColor.withOpacity(0.55),
                              width: 1.5,
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF943C31), Color(0xFF4F1711)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              border: Border.all(color: goldColor, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: primaryColor.withOpacity(0.45),
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$currentCount',
                                  style: const TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  _target > 0
                                      ? '$stepCount / $_target'
                                      : 'تسبيح مفتوح',
                                  style: const TextStyle(
                                    color: Color(0xFFEADEDA),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      tooltip: 'تصفير العداد',
                      icon: const Icon(Icons.refresh),
                      onPressed: _resetCurrentCount,
                    ),
                    IconButton(
                      tooltip: 'اللمس في أي مكان',
                      icon: Icon(
                        _tapAnywhere
                            ? Icons.touch_app
                            : Icons.touch_app_outlined,
                        color: _tapAnywhere ? goldColor : null,
                      ),
                      onPressed: () async {
                        final prefs = await SharedPreferences.getInstance();
                        setState(() => _tapAnywhere = !_tapAnywhere);
                        await prefs.setBool('tap_anywhere', _tapAnywhere);
                      },
                    ),
                    IconButton(
                      tooltip: 'الصوت',
                      icon: Icon(
                          _soundEnabled ? Icons.volume_up : Icons.volume_off),
                      onPressed: () async {
                        final prefs = await SharedPreferences.getInstance();
                        setState(() => _soundEnabled = !_soundEnabled);
                        await prefs.setBool('sound_enabled', _soundEnabled);
                      },
                    ),
                    IconButton(
                      tooltip: 'وضع التركيز الكامل',
                      icon: const Icon(Icons.fullscreen),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _FullscreenTasbihPage(
                              dhikrText: currentText,
                              initialCount: currentCount,
                              onTapIncrement: _incrementCount,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (_tapAnywhere) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _incrementCount,
        child: content,
      );
    }
    return content;
  }

  @override
  Widget build(BuildContext context) {
    Widget bodyContent;
    switch (_selectedPage) {
      case 0:
        bodyContent = _buildTasbihBody();
        break;
      case 1:
        bodyContent = const AdhkarScreen();
        break;
      case 2:
        bodyContent = DuasScreen(isDark: widget.isDark);
        break;
      case 3:
        bodyContent = const QuranScreen();
        break;
      case 4:
        bodyContent = const PrayerQiblaScreen();
        break;
      case 5:
        bodyContent = StatsScreen(
          todayCount: _todayCount,
          totalCount: _totalCount,
          streak: _streak,
          dhikrCounts: _dhikrCounts,
        );
        break;
      case 6:
        bodyContent = RemindersScreen(isDark: widget.isDark);
        break;
      default:
        bodyContent = _buildTasbihBody();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedPage]),
        actions: [
          IconButton(
            icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF823329)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.mosque, color: Color(0xFFC59B6D), size: 46),
                  SizedBox(height: 8),
                  Text(
                    'المسبحة والأذكار',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            _drawerItem(0, 'المسبحة', Icons.fingerprint),
            _drawerItem(1, 'الأذكار', Icons.menu_book),
            _drawerItem(2, 'الأدعية', Icons.volunteer_activism),
            _drawerItem(3, 'القرآن الكريم', Icons.auto_stories),
            _drawerItem(4, 'الصلاة والقبلة', Icons.mosque),
            const Divider(),
            _drawerItem(5, 'الإحصائيات', Icons.bar_chart),
            _drawerItem(6, 'التنبيهات الصوتية', Icons.notifications_active),
          ],
        ),
      ),
      body: bodyContent,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(
              color: const Color(0xFFC59B6D).withOpacity(0.45),
              width: 1.2,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 12,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: NavigationBar(
            selectedIndex: _selectedPage < 5 ? _selectedPage : 0,
            onDestinationSelected: (idx) => setState(() => _selectedPage = idx),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.fingerprint), label: 'المسبحة'),
              NavigationDestination(
                  icon: Icon(Icons.menu_book), label: 'الأذكار'),
              NavigationDestination(
                  icon: Icon(Icons.volunteer_activism), label: 'الأدعية'),
              NavigationDestination(
                  icon: Icon(Icons.auto_stories), label: 'القرآن'),
              NavigationDestination(
                  icon: Icon(Icons.mosque), label: 'الصلاة'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerItem(int index, String title, IconData icon) {
    final iconColor = widget.isDark
        ? const Color(0xFFC59B6D)
        : const Color(0xFF823329);
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(title),
      selected: _selectedPage == index,
      onTap: () {
        setState(() => _selectedPage = index);
        Navigator.pop(context);
      },
    );
  }
}

class _FullscreenTasbihPage extends StatefulWidget {
  final String dhikrText;
  final int initialCount;
  final VoidCallback onTapIncrement;

  const _FullscreenTasbihPage({
    required this.dhikrText,
    required this.initialCount,
    required this.onTapIncrement,
  });

  @override
  State<_FullscreenTasbihPage> createState() => _FullscreenTasbihPageState();
}

class _FullscreenTasbihPageState extends State<_FullscreenTasbihPage> {
  late int _count;

  @override
  void initState() {
    super.initState();
    _count = widget.initialCount;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF1A0A08),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            widget.onTapIncrement();
            setState(() => _count++);
          },
          child: SafeArea(
            child: Stack(
              children: [
                Positioned(
                  top: 12,
                  left: 12,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.dhikrText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFC59B6D),
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          '$_count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 78,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'المس في أي مكان للتسبيح',
                          style: TextStyle(color: Colors.white54, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
