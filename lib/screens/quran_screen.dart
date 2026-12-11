import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quran/quran.dart' as quran;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _lastReadSurah;

  @override
  void initState() {
    super.initState();
    _loadLastRead();
  }

  Future<void> _loadLastRead() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _lastReadSurah = prefs.getInt('last_read_surah');
    });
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
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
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
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                        color: primaryColor,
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
      ],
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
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
                      Share.share(formatted);
                    },
                    icon: const Icon(Icons.share),
                    label: const Text('مشاركة'),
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
    final textColor = isDark ? const Color(0xFFF5ECE9) : const Color(0xFF2B120F);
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
                  'اضغط على أي آية لنسخها أو مشاركتها',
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
