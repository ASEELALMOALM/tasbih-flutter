import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class PrayerQiblaScreen extends StatefulWidget {
  final bool isDark;
  const PrayerQiblaScreen({super.key, required this.isDark});

  @override
  State<PrayerQiblaScreen> createState() => _PrayerQiblaScreenState();
}

class _PrayerQiblaScreenState extends State<PrayerQiblaScreen> {
  String _selectedCity = 'تعز';
  bool _preAdhanAlert = false;
  int _leadMinutes = 10;
  Timer? _timer;
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  final Map<String, List<double>> _cities = {
    'تعز': [13.5795, 44.0209],
    'صنعاء': [15.3694, 44.1910],
    'عدن': [12.7855, 45.0187],
    'مكة المكرمة': [21.4225, 39.8262],
    'المدينة المنورة': [24.4672, 39.6112],
    'الرياض': [24.7136, 46.6753],
    'جدة': [21.4858, 39.1925],
    'القاهرة': [30.0444, 31.2357],
    'دبي': [25.2048, 55.2708],
    'عمّان': [31.9454, 35.9284],
    'بغداد': [33.3152, 44.3661],
  };

  @override
  void initState() {
    super.initState();
    tzdata.initializeTimeZones();
    _initNotif();
    _loadPrefs();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _initNotif() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifications
        .initialize(const InitializationSettings(android: androidInit));
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('selected_city');
    setState(() {
      if (saved != null && _cities.containsKey(saved)) _selectedCity = saved;
      _preAdhanAlert = prefs.getBool('pre_adhan') ?? false;
      _leadMinutes = prefs.getInt('lead_minutes') ?? 10;
    });
  }

  Future<void> _schedulePrePrayerAlerts(PrayerTimes pt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pre_adhan', _preAdhanAlert);
    await prefs.setInt('lead_minutes', _leadMinutes);

    for (int id = 200; id < 210; id++) {
      await _notifications.cancel(id);
    }
    if (!_preAdhanAlert) return;

    final androidPlugin =
        _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    final list = [
      ('الفجر', pt.fajr),
      ('الظهر', pt.dhuhr),
      ('العصر', pt.asr),
      ('المغرب', pt.maghrib),
      ('العشاء', pt.isha),
    ];

    int id = 200;
    for (final item in list) {
      final alertTime = item.$2.subtract(Duration(minutes: _leadMinutes));
      if (alertTime.isAfter(DateTime.now())) {
        await _notifications.zonedSchedule(
          id++,
          'اقترب وقت صلاة ${item.$1}',
          'متبقي $_leadMinutes دقيقة على أذان ${item.$1}',
          tz.TZDateTime.from(alertTime.toUtc(), tz.UTC),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'pre_adhan_channel',
              'تنبيه ما قبل الصلاة',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    }
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'م' : 'ص';
    return '$hour:$minute $period';
  }

  String _gregorianArabic(DateTime dt) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} م';
  }

  @override
  Widget build(BuildContext context) {
    const primaryMaroon = Color(0xFF823329);
    const warmCream = Color(0xFFEADEDA);
    const mutedGold = Color(0xFFC59B6D);
    final cardColor =
        widget.isDark ? const Color(0xFF2D1411) : const Color(0xFFF7F1EF);

    HijriCalendar.setLocal('ar');
    final hijri = HijriCalendar.now();
    final hijriStr = '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} هـ';
    final gregorianStr = _gregorianArabic(DateTime.now());

    final coords = _cities[_selectedCity]!;
    final myCoords = Coordinates(coords[0], coords[1]);
    final params = CalculationMethod.umm_al_qura.getParameters();
    params.madhab = Madhab.shafi;
    final prayerTimes = PrayerTimes.today(myCoords, params);
    final next = prayerTimes.nextPrayer();
    final qiblaAngle = Qibla(myCoords).direction;

    final nextTime = next != Prayer.none
        ? prayerTimes.timeForPrayer(next)
        : PrayerTimes(
            myCoords,
            DateComponents.from(DateTime.now().add(const Duration(days: 1))),
            params,
          ).fajr;
    final diff =
        nextTime != null ? nextTime.difference(DateTime.now()) : Duration.zero;
    final countdownStr =
        '${diff.inHours.toString().padLeft(2, '0')}:${(diff.inMinutes % 60).toString().padLeft(2, '0')}:${(diff.inSeconds % 60).toString().padLeft(2, '0')}';

    final prayers = [
      ('الفجر', prayerTimes.fajr, Prayer.fajr),
      ('الشروق', prayerTimes.sunrise, Prayer.sunrise),
      ('الظهر', prayerTimes.dhuhr, Prayer.dhuhr),
      ('العصر', prayerTimes.asr, Prayer.asr),
      ('المغرب', prayerTimes.maghrib, Prayer.maghrib),
      ('العشاء', prayerTimes.isha, Prayer.isha),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF823329), Color(0xFF5A211A)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: mutedGold.withOpacity(0.5)),
          ),
          child: Column(
            children: [
              Text(hijriStr,
                  style: GoogleFonts.cairo(
                      color: warmCream,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              Text(gregorianStr,
                  style: GoogleFonts.cairo(
                      color: mutedGold,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Text('المتبقي على الصلاة القادمة: $countdownStr',
                  style: GoogleFonts.cairo(
                      color: warmCream,
                      fontSize: 15,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: DropdownButton<String>(
                  value: _selectedCity,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF4A1812),
                  underline: const SizedBox(),
                  iconEnabledColor: warmCream,
                  style: GoogleFonts.cairo(color: warmCream, fontSize: 15),
                  items: _cities.keys.map((city) {
                    return DropdownMenuItem(
                        value: city, child: Text('المدينة: $city'));
                  }).toList(),
                  onChanged: (val) async {
                    if (val != null) {
                      setState(() => _selectedCity = val);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('selected_city', val);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: mutedGold.withOpacity(0.35)),
          ),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('تنبيه قبل الأذان',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                value: _preAdhanAlert,
                activeColor: primaryMaroon,
                onChanged: (val) {
                  setState(() => _preAdhanAlert = val);
                  _schedulePrePrayerAlerts(prayerTimes);
                },
              ),
              if (_preAdhanAlert)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [10, 15].map((m) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: ChoiceChip(
                        label: Text('قبل $m دقيقة'),
                        selected: _leadMinutes == m,
                        onSelected: (_) {
                          setState(() => _leadMinutes = m);
                          _schedulePrePrayerAlerts(prayerTimes);
                        },
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: mutedGold.withOpacity(0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('مواقيت الصلاة',
                  style: GoogleFonts.cairo(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ...prayers.map((p) {
                final isNext = p.$3 == next;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isNext
                        ? primaryMaroon.withOpacity(widget.isDark ? 0.5 : 0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isNext ? Border.all(color: mutedGold) : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(p.$1,
                          style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: isNext
                                  ? FontWeight.bold
                                  : FontWeight.w600)),
                      Text(_formatTime(p.$2),
                          style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: widget.isDark ? mutedGold : primaryMaroon)),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: mutedGold.withOpacity(0.35)),
          ),
          child: Column(
            children: [
              Text('اتجاه القبلة الحي من $_selectedCity',
                  style: GoogleFonts.cairo(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('${qiblaAngle.toStringAsFixed(1)}° من الشمال',
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      color: widget.isDark ? mutedGold : primaryMaroon,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              StreamBuilder<CompassEvent>(
                stream: FlutterCompass.events,
                builder: (context, snapshot) {
                  final heading = snapshot.data?.heading ?? 0.0;
                  final needleAngle = qiblaAngle - heading;
                  return SizedBox(
                    width: 170,
                    height: 170,
                    child: CustomPaint(
                      painter: QiblaCompassPainter(
                        angleDegrees: needleAngle,
                        isDark: widget.isDark,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class QiblaCompassPainter extends CustomPainter {
  final double angleDegrees;
  final bool isDark;
  QiblaCompassPainter({required this.angleDegrees, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFC59B6D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleDegrees * math.pi / 180);

    final path = Path()
      ..moveTo(0, -radius + 18)
      ..lineTo(-12, 14)
      ..lineTo(0, 4)
      ..lineTo(12, 14)
      ..close();

    canvas.drawPath(path, Paint()..color = const Color(0xFF823329));
    canvas.drawCircle(Offset.zero, 7, Paint()..color = const Color(0xFFC59B6D));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant QiblaCompassPainter oldDelegate) =>
      oldDelegate.angleDegrees != angleDegrees || oldDelegate.isDark != isDark;
}
