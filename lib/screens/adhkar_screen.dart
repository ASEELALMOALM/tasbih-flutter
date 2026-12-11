import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/app_data.dart';
import '../widgets/share_card_sheet.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  double _fontSize = 18.0;
  final Map<String, int> _remainingCounts = {};

  final List<String> _tabTitles = const [
    'الصباح',
    'المساء',
    'النوم',
    'الاستيقاظ',
    'بعد الصلاة',
    'الرقية الشرعية',
    'أذكار متنوعة',
  ];

  List<dynamic> get _allCategories => const [
        AppData.morningAdhkar,
        AppData.eveningAdhkar,
        AppData.sleepAdhkar,
        AppData.wakeupAdhkar,
        AppData.afterPrayerAdhkar,
        AppData.ruqyahAdhkar,
        AppData.dailyLifeAdhkar,
      ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabTitles.length, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  int _getRemaining(int tabIdx, int itemIdx, int defaultCount) {
    final key = '$tabIdx-$itemIdx';
    return _remainingCounts[key] ?? defaultCount;
  }

  void _decrement(int tabIdx, int itemIdx, int defaultCount) {
    final key = '$tabIdx-$itemIdx';
    final current = _remainingCounts[key] ?? defaultCount;
    if (current > 0) {
      HapticFeedback.lightImpact();
      setState(() {
        _remainingCounts[key] = current - 1;
      });
    }
  }

  void _resetCurrentTab() {
    final tabIdx = _tabController.index;
    setState(() {
      _remainingCounts.removeWhere((key, _) => key.startsWith('$tabIdx-'));
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final cardColor = isDark ? const Color(0xFF2D1411) : Colors.white;

    return Column(
      children: [
        Container(
          color: isDark ? const Color(0xFF230E0C) : const Color(0xFFF7F1EF),
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: isDark ? const Color(0xFFC59B6D) : primaryColor,
            unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
            indicatorColor: const Color(0xFFC59B6D),
            indicatorWeight: 3,
            tabs: _tabTitles.map((t) => Tab(text: t)).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  decoration: InputDecoration(
                    hintText: 'ابحث في الأذكار...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    filled: true,
                    fillColor: cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'تصغير الخط',
                onPressed: () => setState(() {
                  if (_fontSize > 14) _fontSize -= 2;
                }),
                icon: const Icon(Icons.text_decrease),
              ),
              IconButton(
                tooltip: 'تكبير الخط',
                onPressed: () => setState(() {
                  if (_fontSize < 28) _fontSize += 2;
                }),
                icon: const Icon(Icons.text_increase),
              ),
              IconButton(
                tooltip: 'إعادة ضبط القسم',
                onPressed: _resetCurrentTab,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: List.generate(_allCategories.length, (tabIdx) {
              final items = _allCategories[tabIdx] as List<dynamic>;
              final filtered = <dynamic>[];
              for (int i = 0; i < items.length; i++) {
                final item = items[i];
                final text = item['text'] as String;
                final virtue = (item['virtue'] ?? '') as String;
                if (_searchQuery.isEmpty ||
                    text.contains(_searchQuery) ||
                    virtue.contains(_searchQuery)) {
                  filtered.add({'idx': i, 'item': item});
                }
              }

              if (filtered.isEmpty) {
                return const Center(
                  child: Text('لا توجد أذكار مطابقة للبحث'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: filtered.length,
                itemBuilder: (context, idx) {
                  final origIdx = filtered[idx]['idx'] as int;
                  final item = filtered[idx]['item'];
                  final text = item['text'] as String;
                  final virtue = (item['virtue'] ?? '') as String;
                  final target = item['count'] as int;
                  final remaining = _getRemaining(tabIdx, origIdx, target);
                  final isDone = remaining == 0;

                  return Card(
                    color: cardColor,
                    elevation: isDone ? 0.5 : 2,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isDone
                            ? const Color(0xFFC59B6D)
                            : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _decrement(tabIdx, origIdx, target),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              text,
                              style: TextStyle(
                                fontSize: _fontSize,
                                height: 1.7,
                                color: isDone
                                    ? (isDark
                                        ? Colors.white54
                                        : Colors.black45)
                                    : null,
                              ),
                            ),
                            if (virtue.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                virtue,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFC59B6D),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.copy, size: 19),
                                      onPressed: () {
                                        Clipboard.setData(
                                            ClipboardData(text: text));
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text('تم نسخ الذكر'),
                                            duration: Duration(seconds: 1),
                                          ),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.share, size: 19),
                                      onPressed: () => ShareCardSheet.show(
                                        context,
                                        title: _tabTitles[tabIdx],
                                        body: text,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? const Color(0xFFC59B6D)
                                        : primaryColor,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: isDone
                                      ? const Icon(Icons.check,
                                          color: Colors.white, size: 18)
                                      : Text(
                                          '$remaining / $target',
                                          style: const TextStyle(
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
                    ),
                  );
                },
              );
            }),
          ),
        ),
      ],
    );
  }
}
