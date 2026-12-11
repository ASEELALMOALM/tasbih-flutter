import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StatsScreen extends StatelessWidget {
  final bool isDark;
  final int todayCount;
  final int totalCount;
  final int streakDays;
  final Map<String, int> dhikrCounts;

  const StatsScreen({
    super.key,
    required this.isDark,
    required this.todayCount,
    required this.totalCount,
    required this.streakDays,
    required this.dhikrCounts,
  });

  @override
  Widget build(BuildContext context) {
    const primaryMaroon = Color(0xFF823329);
    const warmCream = Color(0xFFEADEDA);
    final cardColor =
        isDark ? const Color(0xFF2D1411) : const Color(0xFFF7F1EF);

    final sortedEntries = dhikrCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = sortedEntries.isNotEmpty && sortedEntries.first.value > 0
        ? sortedEntries.first.value
        : 1;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _statCard('اليوم', '$todayCount', Icons.today, cardColor,
                primaryMaroon, warmCream),
            const SizedBox(width: 10),
            _statCard('الإجمالي', '$totalCount', Icons.all_inclusive, cardColor,
                primaryMaroon, warmCream),
            const SizedBox(width: 10),
            _statCard('السلسلة', '$streakDays يوم', Icons.local_fire_department,
                cardColor, primaryMaroon, warmCream),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'تفاصيل التسبيحات',
          style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (sortedEntries.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'ابدأ بالتسبيح لتظهر إحصائياتك هنا',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(fontSize: 15),
            ),
          )
        else
          ...sortedEntries.map((e) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(e.key,
                          style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      Text('${e.value}',
                          style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              color: isDark ? warmCream : primaryMaroon)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: e.value / maxVal,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: isDark
                        ? warmCream.withOpacity(0.15)
                        : primaryMaroon.withOpacity(0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isDark ? warmCream : primaryMaroon,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color cardColor,
      Color primaryMaroon, Color warmCream) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: primaryMaroon.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: isDark ? warmCream : primaryMaroon),
            const SizedBox(height: 6),
            Text(value,
                style: GoogleFonts.cairo(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label, style: GoogleFonts.cairo(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
