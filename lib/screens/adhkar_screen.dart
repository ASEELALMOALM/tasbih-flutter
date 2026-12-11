import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/app_data.dart';

class AdhkarScreen extends StatefulWidget {
  final bool isDark;
  const AdhkarScreen({super.key, required this.isDark});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  late bool _isMorning;
  double _fontSize = 18;
  late List<int> _morningCounts;
  late List<int> _eveningCounts;

  @override
  void initState() {
    super.initState();
    final hour = DateTime.now().hour;
    _isMorning = hour >= 4 && hour < 14;
    _resetCounts();
  }

  void _resetCounts() {
    _morningCounts = AppData.morningAdhkar.map((e) => e.target).toList();
    _eveningCounts = AppData.eveningAdhkar.map((e) => e.target).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _isMorning ? AppData.morningAdhkar : AppData.eveningAdhkar;
    final counts = _isMorning ? _morningCounts : _eveningCounts;
    final cardColor = widget.isDark ? const Color(0xFF1E293B) : Colors.white;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('الصباح'),
                      icon: Icon(Icons.wb_sunny_outlined),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('المساء'),
                      icon: Icon(Icons.nights_stay_outlined),
                    ),
                  ],
                  selected: {_isMorning},
                  onSelectionChanged: (val) {
                    setState(() => _isMorning = val.first);
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'تصغير الخط',
                icon: const Icon(Icons.text_decrease),
                onPressed: () => setState(() {
                  if (_fontSize > 14) _fontSize -= 2;
                }),
              ),
              IconButton(
                tooltip: 'تكبير الخط',
                icon: const Icon(Icons.text_increase),
                onPressed: () => setState(() {
                  if (_fontSize < 28) _fontSize += 2;
                }),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final remaining = counts[index];
              final done = remaining == 0;

              return GestureDetector(
                onTap: () {
                  if (remaining > 0) {
                    HapticFeedback.lightImpact();
                    setState(() => counts[index]--);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: done
                        ? const Color(0xFF059669).withOpacity(0.18)
                        : cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: done
                          ? const Color(0xFF10B981)
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        item.text,
                        style: GoogleFonts.cairo(
                          fontSize: _fontSize,
                          height: 1.7,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.fadl,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: widget.isDark
                              ? Colors.white60
                              : Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.copy, size: 20),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: item.text));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم نسخ الذكر'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 6),
                            decoration: BoxDecoration(
                              color: done
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF059669),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              done ? 'تم ✓' : 'المتبقي: $remaining',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
