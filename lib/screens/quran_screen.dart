import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quran/quran.dart' as quran;
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/share_card_sheet.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _lastReadSurah;
  int _selectedSection = 0; // 0: السور، 1: الأجزاء، 2: العلامات

  int _khatmaPagesRead = 0;
  int _khatmaDailyGoal = 4;
  List<dynamic> _bookmarks = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final bmRaw = prefs.getString('quran_bookmarks');
    List<dynamic> bmList = [];
    if (bmRaw != null) {
      bmList = jsonDecode(bmRaw) as List<dynamic>;
    }
    if (!mounted) return;
    setState(() {
      _lastReadSurah = prefs.getInt('last_read_surah');
      _khatmaPagesRead = prefs.getInt('khatma_pages_read') ?? 0;
      _khatmaDailyGoal = prefs.getInt('khatma_daily_goal') ?? 4;
      _bookmarks = bmList;
    });
  }

  Future<void> _updateKhatma(int delta) async {
    final prefs = await SharedPreferences.getInstance();
    final next = (_khatmaPagesRead + delta).clamp(0, quran.totalPagesCount);
    await prefs.setInt('khatma_pages_read', next);
    if (!mounted) return;
    setState(() => _khatmaPagesRead = next);
  }

  Future<void> _setDailyGoal(int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('khatma_daily_goal', goal);
    if (!mounted) return;
    setState(() => _khatmaDailyGoal = goal);
  }

  Future<void> _removeBookmark(int index) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _bookmarks.removeAt(index));
    await prefs.setString('quran_bookmarks', jsonEncode(_bookmarks));
  }

  Future<void> _openSurah(int surahNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_read_surah', surahNumber);
    if (!mounted) return;
    setState(() => _lastReadSurah = surahNumber);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahDetailScreen(surahNumber: surahNumber),
      ),
    );
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildKhatmaCard(Color cardColor, Color primaryColor) {
    final progress = _khatmaPagesRead / quran.totalPagesCount;
    return Card(
      color: cardColor,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'متابعة ختمة القرآن (الورد اليومي)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                Text(
                  '$_khatmaPagesRead / ${quran.totalPagesCount} صفحة',
                  style: const TextStyle(
                    color: Color(0xFFC59B6D),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              color: const Color(0xFFC59B6D),
              backgroundColor: primaryColor.withOpacity(0.15),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 6,
                  children: [4, 10, 20].map((g) {
                    final selected = _khatmaDailyGoal == g;
                    return ChoiceChip(
                      label: Text('$g ص'),
                      selected: selected,
                      selectedColor: primaryColor,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontSize: 12,
                      ),
                      onSelected: (_) => _setDailyGoal(g),
                    );
                  }).toList(),
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'تصفير الختمة',
                      icon: const Icon(Icons.refresh, size: 20),
                      onPressed: () => _updateKhatma(-_khatmaPagesRead),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      onPressed: () => _updateKhatma(_khatmaDailyGoal),
                      icon: const Icon(Icons.check, size: 16),
                      label: Text('أتممت $_khatmaDailyGoal ص'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final cardColor = isDark ? const Color(0xFF2D1411) : Colors.white;

    final surahs = List.generate(114, (i) => i + 1).where((s) {
      if (_searchQuery.isEmpty) return true;
      final ar = quran.getSurahNameArabic(s);
      final en = quran.getSurahName(s).toLowerCase();
      return ar.contains(_searchQuery) ||
          en.contains(_searchQuery.toLowerCase()) ||
          s.toString() == _searchQuery;
    }).toList();

    return Column(
      children: [
        _buildKhatmaCard(cardColor, primaryColor),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              _sectionChip(0, 'السور (114)', primaryColor),
              const SizedBox(width: 8),
              _sectionChip(1, 'الأجزاء (30)', primaryColor),
              const SizedBox(width: 8),
              _sectionChip(2, 'العلامات (${_bookmarks.length})', primaryColor),
            ],
          ),
        ),
        if (_selectedSection == 0) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
              decoration: InputDecoration(
                hintText: 'ابحث باسم السورة أو رقمها...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: cardColor,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (_lastReadSurah != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: InkWell(
                onTap: () => _openSurah(_lastReadSurah!),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.bookmark, color: Color(0xFFC59B6D)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'متابعة القراءة: سورة ${quran.getSurahNameArabic(_lastReadSurah!)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios,
                          color: Colors.white70, size: 16),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: surahs.length,
              itemBuilder: (context, index) {
                final s = surahs[index];
                final isMakki = quran.getPlaceOfRevelation(s) == 'Makkah';
                final verses = quran.getVerseCount(s);

                return Card(
                  color: cardColor,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    onTap: () => _openSurah(s),
                    leading: CircleAvatar(
                      backgroundColor: primaryColor.withOpacity(0.15),
                      child: Text(
                        '$s',
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFFC59B6D)
                              : primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      'سورة ${quran.getSurahNameArabic(s)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                    subtitle: Text(
                      '${isMakki ? 'مكية' : 'مدنية'} • $verses آية',
                      style: const TextStyle(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.menu_book_rounded,
                        color: Color(0xFFC59B6D)),
                  ),
                );
              },
            ),
          ),
        ] else if (_selectedSection == 1) ...[
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: quran.totalJuzCount,
              itemBuilder: (context, idx) {
                final juzNum = idx + 1;
                final juzData = quran.getSurahAndVersesFromJuz(juzNum);
                final firstSurah = juzData.keys.first;
                return Card(
                  color: cardColor,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JuzDetailScreen(juzNumber: juzNum),
                      ),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: primaryColor.withOpacity(0.15),
                      child: Text(
                        '$juzNum',
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFFC59B6D)
                              : primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      'الجزء $juzNum',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                    subtitle: Text(
                      'يبدأ من سورة ${quran.getSurahNameArabic(firstSurah)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.auto_stories,
                        color: Color(0xFFC59B6D)),
                  ),
                );
              },
            ),
          ),
        ] else ...[
          Expanded(
            child: _bookmarks.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد علامات محفوظة بعد.\nاضغط على أي آية داخل السورة لحفظها.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _bookmarks.length,
                    itemBuilder: (context, idx) {
                      final bm = _bookmarks[idx];
                      final surah = bm['surah'] as int;
                      final verse = bm['verse'] as int;
                      final text = bm['text'] as String;
                      return Card(
                        color: cardColor,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          onTap: () => _openSurah(surah),
                          title: Text(
                            'سورة ${quran.getSurahNameArabic(surah)} • آية $verse',
                            style: const TextStyle(
                              color: Color(0xFFC59B6D),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            text,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.amiriQuran(fontSize: 17),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.redAccent),
                            onPressed: () => _removeBookmark(idx),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }

  Widget _sectionChip(int idx, String label, Color primaryColor) {
    final selected = _selectedSection == idx;
    return Expanded(
      child: ChoiceChip(
        label: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : null,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        selected: selected,
        selectedColor: primaryColor,
        onSelected: (_) => setState(() => _selectedSection = idx),
      ),
    );
  }
}

class SurahDetailScreen extends StatefulWidget {
  final int surahNumber;
  const SurahDetailScreen({super.key, required this.surahNumber});

  @override
  State<SurahDetailScreen> createState() => _SurahDetailScreenState();
}

class _SurahDetailScreenState extends State<SurahDetailScreen> {
  double _fontSize = 23.0;

  Future<void> _saveBookmark(int verseNum, String verseText) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('quran_bookmarks');
    final list = raw != null ? (jsonDecode(raw) as List<dynamic>) : <dynamic>[];
    list.insert(0, {
      'surah': widget.surahNumber,
      'verse': verseNum,
      'text': verseText,
    });
    await prefs.setString('quran_bookmarks', jsonEncode(list));
  }

  void _showVerseActions(int verseNum, String verseText) {
    final surahName = quran.getSurahNameArabic(widget.surahNumber);
    final formatted = '$verseText\n[سورة $surahName - آية $verseNum]';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'سورة $surahName • الآية $verseNum',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFC59B6D),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                verseText,
                textAlign: TextAlign.center,
                style: GoogleFonts.amiriQuran(fontSize: 20, height: 1.8),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      await _saveBookmark(verseNum, verseText);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم حفظ الآية في العلامات'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.bookmark_add),
                    label: const Text('حفظ علامة'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: formatted));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم نسخ الآية'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('نسخ'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ShareCardSheet.show(
                        context,
                        title: 'سورة $surahName • آية $verseNum',
                        body: verseText,
                      );
                    },
                    icon: const Icon(Icons.image),
                    label: const Text('بطاقة مشاركة'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final pageBg = isDark ? const Color(0xFF2D1411) : const Color(0xFFFDF8F5);
    final textColor =
        isDark ? const Color(0xFFF5ECE9) : const Color(0xFF2B120F);
    const goldColor = Color(0xFFC59B6D);

    final verseCount = quran.getVerseCount(widget.surahNumber);
    final isMakki = quran.getPlaceOfRevelation(widget.surahNumber) == 'Makkah';
    final showBasmala = widget.surahNumber != 1 && widget.surahNumber != 9;
    final surahName = quran.getSurahNameArabic(widget.surahNumber);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('سورة $surahName'),
          actions: [
            IconButton(
              icon: const Icon(Icons.text_decrease),
              onPressed: () => setState(() {
                if (_fontSize > 17) _fontSize -= 2;
              }),
            ),
            IconButton(
              icon: const Icon(Icons.text_increase),
              onPressed: () => setState(() {
                if (_fontSize < 34) _fontSize += 2;
              }),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: pageBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: goldColor, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(isDark ? 0.25 : 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: goldColor.withOpacity(0.6)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'سُورَةُ $surahName',
                        style: GoogleFonts.amiriQuran(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: isDark ? goldColor : primaryColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${isMakki ? 'مكية' : 'مدنية'} • $verseCount آية',
                        style: const TextStyle(
                          fontSize: 13,
                          color: goldColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showBasmala) ...[
                  const SizedBox(height: 16),
                  Text(
                    quran.basmala,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiriQuran(
                      fontSize: _fontSize + 2,
                      color: goldColor,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text.rich(
                  TextSpan(
                    children: List.generate(verseCount, (index) {
                      final verseNum = index + 1;
                      final verseText = quran.getVerse(
                        widget.surahNumber,
                        verseNum,
                        verseEndSymbol: true,
                      );
                      return TextSpan(
                        text: '$verseText ',
                        style: GoogleFonts.amiriQuran(
                          fontSize: _fontSize,
                          height: 2.15,
                          color: textColor,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => _showVerseActions(verseNum, verseText),
                      );
                    }),
                  ),
                  textAlign: TextAlign.justify,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 18),
                const Text(
                  'اضغط على أي آية لحفظها أو مشاركتها كبطاقة',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: goldColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class JuzDetailScreen extends StatefulWidget {
  final int juzNumber;
  const JuzDetailScreen({super.key, required this.juzNumber});

  @override
  State<JuzDetailScreen> createState() => _JuzDetailScreenState();
}

class _JuzDetailScreenState extends State<JuzDetailScreen> {
  double _fontSize = 23.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF2D1411) : const Color(0xFFFDF8F5);
    final textColor =
        isDark ? const Color(0xFFF5ECE9) : const Color(0xFF2B120F);
    const goldColor = Color(0xFFC59B6D);
    final juzData = quran.getSurahAndVersesFromJuz(widget.juzNumber);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('الجزء ${widget.juzNumber}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.text_decrease),
              onPressed: () => setState(() {
                if (_fontSize > 17) _fontSize -= 2;
              }),
            ),
            IconButton(
              icon: const Icon(Icons.text_increase),
              onPressed: () => setState(() {
                if (_fontSize < 34) _fontSize += 2;
              }),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: pageBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: goldColor, width: 1.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: juzData.entries.map((entry) {
                final surahNum = entry.key;
                final startV = entry.value[0];
                final endV = entry.value[1];
                final verses = <String>[];
                for (int v = startV; v <= endV; v++) {
                  verses.add(
                    quran.getVerse(surahNum, v, verseEndSymbol: true),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'سورة ${quran.getSurahNameArabic(surahNum)}',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiriQuran(
                          fontSize: 22,
                          color: goldColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      verses.join(' '),
                      textAlign: TextAlign.justify,
                      style: GoogleFonts.amiriQuran(
                        fontSize: _fontSize,
                        height: 2.1,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
