import 'package:flutter/material.dart';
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
  double _fontSize = 24.0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final verseCount = quran.getVerseCount(widget.surahNumber);
    final showBasmala = widget.surahNumber != 1 && widget.surahNumber != 9;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('سورة ${quran.getSurahNameArabic(widget.surahNumber)}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.text_decrease),
              onPressed: () => setState(() {
                if (_fontSize > 18) _fontSize -= 2;
              }),
            ),
            IconButton(
              icon: const Icon(Icons.text_increase),
              onPressed: () => setState(() {
                if (_fontSize < 36) _fontSize += 2;
              }),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (showBasmala)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  quran.basmala,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.amiriQuran(
                    fontSize: _fontSize + 2,
                    color: const Color(0xFFC59B6D),
                  ),
                ),
              ),
            ...List.generate(verseCount, (index) {
              final verseNum = index + 1;
              final verseText = quran.getVerse(
                widget.surahNumber,
                verseNum,
                verseEndSymbol: true,
              );
              return InkWell(
                onLongPress: () {
                  Share.share(
                    '$verseText\n[سورة ${quran.getSurahNameArabic(widget.surahNumber)} - آية $verseNum]',
                  );
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? Colors.white12 : Colors.black12,
                      ),
                    ),
                  ),
                  child: Text(
                    verseText,
                    textAlign: TextAlign.justify,
                    style: GoogleFonts.amiriQuran(
                      fontSize: _fontSize,
                      height: 2.0,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            const Text(
              'ملاحظة: اضغط مطوّلاً على أي آية لمشاركتها',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFFC59B6D)),
            ),
          ],
        ),
      ),
    );
  }
}
