import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerQiblaScreen extends StatefulWidget {
  final bool isDark;
  const PrayerQiblaScreen({super.key, required this.isDark});

  @override
  State<PrayerQiblaScreen> createState() => _PrayerQiblaScreenState();
}

class _PrayerQiblaScreenState extends State<PrayerQiblaScreen> {
  String _selectedCity = 'تعز';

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
    _loadCity();
  }

  Future<void> _loadCity() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('selected_city');
    if (saved != null && _cities.containsKey(saved)) {
      setState(() => _selectedCity = saved);
    }
  }

  Future<void> _saveCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_city', city);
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
        // بطاقة التاريخ الهجري والميلادي + اختيار المدينة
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
              Text(
                hijriStr,
                style: GoogleFonts.cairo(
                  color: warmCream,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                gregorianStr,
                style: GoogleFonts.cairo(
                  color: mutedGold,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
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
                    return DropdownMenuItem(value: city, child: Text('المدينة: $city'));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedCity = val);
                      _saveCity(val);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // مواقيت الصلاة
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
              Text(
                'مواقيت الصلاة',
                style: GoogleFonts.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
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
                    border: isNext
                        ? Border.all(color: mutedGold)
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        p.$1,
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight:
                              isNext ? FontWeight.bold : FontWeight.w600,
                        ),
                      ),
                      Text(
                        _formatTime(p.$2),
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: widget.isDark ? mutedGold : primaryMaroon,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // اتجاه القبلة
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: mutedGold.withOpacity(0.35)),
          ),
          child: Column(
            children: [
              Text(
                'اتجاه القبلة من $_selectedCity',
                style: GoogleFonts.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${qiblaAngle.toStringAsFixed(1)}° من الشمال',
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  color: widget.isDark ? mutedGold : primaryMaroon,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 170,
                height: 170,
                child: CustomPaint(
                  painter: QiblaCompassPainter(
                    angleDegrees: qiblaAngle,
                    isDark: widget.isDark,
                  ),
                ),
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

    final ringPaint = Paint()
      ..color = const Color(0xFFC59B6D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(center, radius, ringPaint);

    // حرف الشمال (ش) في الأعلى
    final tp = TextPainter(
      text: TextSpan(
        text: 'ش',
        style: TextStyle(
          color: isDark ? const Color(0xFFEADEDA) : const Color(0xFF823329),
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, 12));

    // سهم القبلة
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleDegrees * math.pi / 180);

    final arrowPaint = Paint()
      ..color = const Color(0xFF823329)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, -radius + 22)
      ..lineTo(-11, 14)
      ..lineTo(0, 4)
      ..lineTo(11, 14)
      ..close();

    canvas.drawPath(path, arrowPaint);
    canvas.drawCircle(
      Offset.zero,
      7,
      Paint()..color = const Color(0xFFC59B6D),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant QiblaCompassPainter oldDelegate) =>
      oldDelegate.angleDegrees != angleDegrees || oldDelegate.isDark != isDark;
}
