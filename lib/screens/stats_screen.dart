import 'package:flutter/material.dart';

class StatsScreen extends StatelessWidget {
  final int todayCount;
  final int totalCount;
  final int streak;
  final Map<String, int> dhikrCounts;

  const StatsScreen({
    super.key,
    required this.todayCount,
    required this.totalCount,
    required this.streak,
    required this.dhikrCounts,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final cardColor = isDark ? const Color(0xFF2D1411) : Colors.white;

    final sortedEntries = dhikrCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = sortedEntries.isNotEmpty && sortedEntries.first.value > 0
        ? sortedEntries.first.value
        : 1;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            _statCard('اليوم', '$todayCount', Icons.today, primaryColor, cardColor),
            const SizedBox(width: 10),
            _statCard('الإجمالي', '$totalCount', Icons.all_inclusive,
                const Color(0xFFC59B6D), cardColor),
            const SizedBox(width: 10),
            _statCard('التتابع', '$streak يوم', Icons.local_fire_department,
                Colors.deepOrange, cardColor),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'الأذكار الأكثر تكراراً',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (sortedEntries.isEmpty)
          Card(
            color: cardColor,
            child: const Padding(
              padding: EdgeInsets.all(20),
              child: Text('ابدأ بالتسبيح لتظهر إحصائياتك هنا',
                  textAlign: TextAlign.center),
            ),
          )
        else
          ...sortedEntries.map((e) {
            return Card(
              color: cardColor,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            e.key,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          '${e.value}',
                          style: const TextStyle(
                            color: Color(0xFFC59B6D),
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: e.value / maxVal,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(6),
                      color: primaryColor,
                      backgroundColor: primaryColor.withOpacity(0.15),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color,
      Color cardColor) {
    return Expanded(
      child: Card(
        color: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 6),
              Text(
                value,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
