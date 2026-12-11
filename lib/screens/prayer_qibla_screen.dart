import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:adhan/adhan.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class PrayerQiblaScreen extends StatefulWidget {
  const PrayerQiblaScreen({super.key});

  @override
  State<PrayerQiblaScreen> createState() => _PrayerQiblaScreenState();
}

class _PrayerQiblaScreenState extends State<PrayerQiblaScreen> {
  final Map<String, Coordinates> _cities = {
    'تعز': Coordinates(13.5789, 44.0219),
    'صنعاء': Coordinates(15.3694, 44.1910),
    'عدن': Coordinates(12.7855, 45.0187),
    'مكة المكرمة': Coordinates(21.4225, 39.8262),
    'المدينة المنورة': Coordinates(24.4672, 39.6112),
    'الرياض': Coordinates(24.7136, 46.6753),
    'القاهرة': Coordinates(30.0444, 31.2357),
    'دبي': Coordinates(25.2048, 55.2708),
  };

  String _selectedCity = 'تعز';
  bool _preAdhanEnabled = false;
  int _preAdhanMinutes = 10;
  Timer? _countdownTimer;
  Duration _timeRemaining = Duration.zero;
  String _nextPrayerName = '';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initTimezonesAndNotifications();
    _loadPrefs();
    _updateCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateCountdown();
    });
  }

  Future<void> _initTimezonesAndNotifications() async {
    try {
      tz.initializeTimeZones();
    } catch (_) {}
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _notifications.initialize(initSettings);
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      final savedCity = prefs.getString('prayer_city');
      if (savedCity != null && _cities.containsKey(savedCity)) {
        _selectedCity = savedCity;
      }
      _preAdhanEnabled = prefs.getBool('pre_adhan_enabled') ?? false;
      _preAdhanMinutes = prefs.getInt('pre_adhan_minutes') ?? 10;
    });
    _updateCountdown();
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('prayer_city', _selectedCity);
    await prefs.setBool('pre_adhan_enabled', _preAdhanEnabled);
    await prefs.setInt('pre_adhan_minutes', _preAdhanMinutes);
  }

  PrayerTimes _getPrayerTimes([DateTime? date]) {
    final coords = _cities[_selectedCity]!;
    final params = CalculationMethod.umm_al_qura.getParameters();
    params.madhab = Madhab.shafi;
    final targetDate = date ?? DateTime.now();
    return PrayerTimes(
      coords,
      DateComponents.from(targetDate),
      params,
    );
  }

  void _updateCountdown() {
    final now = DateTime.now();
    final times = _getPrayerTimes(now);
    final prayers = <MapEntry<String, DateTime>>[
      MapEntry('الفجر', times.fajr),
      MapEntry('الظهر', times.dhuhr),
      MapEntry('العصر', times.asr),
      MapEntry('المغرب', times.maghrib),
      MapEntry('العشاء', times.isha),
    ];

    String nextName = 'الفجر';
    DateTime nextTime =
        _getPrayerTimes(now.add(const Duration(days: 1))).fajr;

    for (final p in prayers) {
      if (p.value.isAfter(now)) {
        nextName = p.key;
        nextTime = p.value;
        break;
      }
    }

    if (mounted) {
      setState(() {
        _nextPrayerName = nextName;
        _timeRemaining = nextTime.difference(now);
      });
    }
  }

  Future<void> _schedulePrePrayerNotifications() async {
    for (int id = 200; id < 205; id++) {
      await _notifications.cancel(id);
    }
    if (!_preAdhanEnabled) return;

    final now = DateTime.now();
    final times = _getPrayerTimes(now);
    final list = [
      MapEntry('الفجر', times.fajr),
      MapEntry('الظهر', times.dhuhr),
      MapEntry('العصر', times.asr),
      MapEntry('المغرب', times.maghrib),
      MapEntry('العشاء', times.isha),
    ];

    for (int i = 0; i < list.length; i++) {
      final alertTime =
          list[i].value.subtract(Duration(minutes: _preAdhanMinutes));
      if (alertTime.isAfter(now)) {
        try {
          await _notifications.zonedSchedule(
            200 + i,
            'اقترب وقت صلاة ${list[i].key}',
            'متبقي $_preAdhanMinutes دقيقة على أذان ${list[i].key} في $_selectedCity',
            tz.TZDateTime.from(alertTime, tz.local),
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'pre_adhan_channel',
                'تنبيهات قبل الصلاة',
                channelDescription: 'تنبيه قبل دخول وقت الصلاة',
                importance: Importance.high,
                priority: Priority.high,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (_) {}
      }
    }
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final period = dt.hour >= 12 ? 'م' : 'ص';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour:$min $period';
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final cardColor = isDark ? const Color(0xFF2D1411) : Colors.white;
    const goldColor = Color(0xFFC59B6D);
    final times = _getPrayerTimes();
    final qiblaDirection = Qibla(_cities[_selectedCity]!).direction;
    final hijri = HijriCalendar.now();

    final prayerRows = [
      {'name': 'الفجر', 'time': times.fajr, 'icon': Icons.wb_twilight},
      {'name': 'الشروق', 'time': times.sunrise, 'icon': Icons.wb_sunny_outlined},
      {'name': 'الظهر', 'time': times.dhuhr, 'icon': Icons.wb_sunny},
      {'name': 'العصر', 'time': times.asr, 'icon': Icons.sunny_snowing},
      {'name': 'المغرب', 'time': times.maghrib, 'icon': Icons.nights_stay_outlined},
      {'name': 'العشاء', 'time': times.isha, 'icon': Icons.bedtime},
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF8E392E), Color(0xFF531A14)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: goldColor.withOpacity(0.5), width: 1.2),
          ),
          child: Column(
            children: [
              Text(
                '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} هـ',
                style: const TextStyle(
                  color: Color(0xFFEADEDA),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'الصلاة القادمة: $_nextPrayerName',
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDuration(_timeRemaining),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedCity,
                dropdownColor: const Color(0xFF4F1711),
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: InputDecoration(
                  labelText: 'المدينة',
                  labelStyle: const TextStyle(color: Color(0xFFEADEDA)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: goldColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                ),
                items: _cities.keys
                    .map((city) => DropdownMenuItem(
                          value: city,
                          child: Text(city),
                        ))
                    .toList(),
                onChanged: (val) async {
                  if (val == null) return;
                  setState(() => _selectedCity = val);
                  await _savePrefs();
                  _updateCountdown();
                  await _schedulePrePrayerNotifications();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: cardColor,
          child: Column(
            children: prayerRows.map((row) {
              final name = row['name'] as String;
              final time = row['time'] as DateTime;
              final icon = row['icon'] as IconData;
              final isNext = name == _nextPrayerName;
              return ListTile(
                leading: Icon(
                  icon,
                  color: isNext ? goldColor : primaryColor,
                ),
                title: Text(
                  name,
                  style: TextStyle(
                    fontWeight: isNext ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                trailing: Text(
                  _formatTime(time),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isNext ? goldColor : null,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: goldColor,
                  title: const Text('تنبيه قبل أذان الصلاة'),
                  subtitle: Text('التذكير قبل دخول الوقت بـ $_preAdhanMinutes دقيقة'),
                  value: _preAdhanEnabled,
                  onChanged: (val) async {
                    setState(() => _preAdhanEnabled = val);
                    await _savePrefs();
                    await _schedulePrePrayerNotifications();
                  },
                ),
                if (_preAdhanEnabled)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('10 دقائق'),
                        selected: _preAdhanMinutes == 10,
                        selectedColor: primaryColor,
                        onSelected: (_) async {
                          setState(() => _preAdhanMinutes = 10);
                          await _savePrefs();
                          await _schedulePrePrayerNotifications();
                        },
                      ),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('15 دقيقة'),
                        selected: _preAdhanMinutes == 15,
                        selectedColor: primaryColor,
                        onSelected: (_) async {
                          setState(() => _preAdhanMinutes = 15);
                          await _savePrefs();
                          await _schedulePrePrayerNotifications();
                        },
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const Text(
                  'بوصلة القبلة الحية',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'زاوية القبلة لمدينة $_selectedCity: ${qiblaDirection.toStringAsFixed(1)}°',
                  style: const TextStyle(color: goldColor),
                ),
                const SizedBox(height: 18),
                StreamBuilder<CompassEvent>(
                  stream: FlutterCompass.events,
                  builder: (context, snapshot) {
                    final heading = snapshot.data?.heading;
                    if (heading == null) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'حساس البوصلة غير متوفر أو يحتاج معايرة بتحريك الهاتف على شكل 8',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    final diff = ((qiblaDirection - heading + 540) % 360 - 180).abs();
                    final isAligned = diff <= 5.0;
                    final dialAngle = -heading * (math.pi / 180);
                    final qiblaAngle = (qiblaDirection - heading) * (math.pi / 180);

                    return Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 210,
                          height: 210,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark
                                ? const Color(0xFF1E0D0B)
                                : const Color(0xFFFDF8F5),
                            border: Border.all(
                              color: isAligned
                                  ? const Color(0xFFFFD54F)
                                  : goldColor,
                              width: isAligned ? 4.0 : 2.5,
                            ),
                            boxShadow: [
                              if (isAligned)
                                BoxShadow(
                                  color: const Color(0xFFFFD54F).withOpacity(0.5),
                                  blurRadius: 22,
                                  spreadRadius: 4,
                                ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.rotate(
                                angle: dialAngle,
                                child: SizedBox(
                                  width: 190,
                                  height: 190,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      const Positioned(
                                        top: 6,
                                        child: Text('ش',
                                            style: TextStyle(
                                                color: Colors.redAccent,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      const Positioned(
                                        bottom: 6,
                                        child: Text('ج',
                                            style: TextStyle(
                                                color: goldColor,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      const Positioned(
                                        right: 8,
                                        child: Text('ق',
                                            style: TextStyle(
                                                color: goldColor,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      const Positioned(
                                        left: 8,
                                        child: Text('غ',
                                            style: TextStyle(
                                                color: goldColor,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                      Container(
                                        width: 140,
                                        height: 140,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: goldColor.withOpacity(0.25),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Transform.rotate(
                                angle: qiblaAngle,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.mosque,
                                      size: 32,
                                      color: isAligned
                                          ? const Color(0xFFFFD54F)
                                          : primaryColor,
                                    ),
                                    Icon(
                                      Icons.navigation,
                                      size: 54,
                                      color: isAligned
                                          ? const Color(0xFFFFD54F)
                                          : primaryColor,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isAligned
                              ? 'أنت متجه نحو القبلة تماماً'
                              : 'اتجاه الهاتف: ${heading.toStringAsFixed(0)}°',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isAligned ? goldColor : null,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
