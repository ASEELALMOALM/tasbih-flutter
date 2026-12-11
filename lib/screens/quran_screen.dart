import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quran/quran.dart' as quran;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuranScreen extends StatefulWidget {
  final bool isDark;
  const QuranScreen({super.key, required this.isDark});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  String _search = '';
  int? _lastSurah;

  @override
  void initState() {
    super.initState();
    _loadLastSurah();
  }

  Future<void> _loadLastSurah() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _lastSurah = prefs.getInt('last_surah'));
  }

  Future<void> _openSurah(int surahNumber) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_surah', surahNumber);
    setState(() => _lastSurah = surahNumber);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: SurahDetailScreen(
            surahNumber: surahNumber,
            isDark: widget.isDark,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryMaroon = Color(0xFF823329);
    const warmCream = Color(0xFFEADEDA);
    const mutedGold = Color(0xFFC59B6D);
    final cardColor =
        widget.isDark ? const Color(0xFF2D1411) : const Color(0xFFF7F1EF);

    final surahs = List.generate(114, (i) => i + 1).where((s) {
      if (_search.trim().isEmpty) return true;
      return quran.getSurahNameArabic(s).contains(_search.trim());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'ابحث عن اسم السورة...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: cardColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) => setState(() => _search = val),
          ),
        ),
        if (_lastSurah != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              tileColor: primaryMaroon,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              leading: const Icon(Icons.bookmark, color: mutedGold),
              title: Text(
                'متابعة القراءة: سورة ${quran.getSurahNameArabic(_lastSurah!)}',
                style: GoogleFonts.cairo(
                    color: warmCream, fontWeight: FontWeight.bold),
              ),
              trailing: const Icon(Icons.arrow_forward_ios,
                  color: warmCream, size: 16),
              onTap: () => _openSurah(_lastSurah!),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: surahs.length,
            itemBuilder: (context, index) {
              final s = surahs[index];
              final place = quran.getPlaceOfRevelation(s) == 'Makkah'
                  ? 'مكية'
                  : 'مدنية';
              final count = quran.getVerseCount(s);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: mutedGold.withOpacity(0.25)),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: primaryMaroon,
                    foregroundColor: warmCream,
                    child: Text('$s',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                  ),
                  title: Text(
                    'سورة ${quran.getSurahNameArabic(s)}',
                    style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  subtitle: Text('$place  •  $count آية',
                      style: GoogleFonts.cairo(fontSize: 13)),
                  trailing: Icon(Icons.menu_book_outlined,
                      color: widget.isDark ? mutedGold : primaryMaroon),
                  onTap: () => _openSurah(s),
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
  final bool isDark;
  const SurahDetailScreen(
      {super.key, required this.surahNumber, required this.isDark});

  @override
  State<SurahDetailScreen> createState() => _SurahDetailScreenState();
}

class _SurahDetailScreenState extends State<SurahDetailScreen> {
  double _fontSize = 24;

  @override
  Widget build(BuildContext context) {
    const primaryMaroon = Color(0xFF823329);
    const mutedGold = Color(0xFFC59B6D);
    final count = quran.getVerseCount(widget.surahNumber);
    final showBasmala = widget.surahNumber != 1 && widget.surahNumber != 9;

    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${quran.getSurahNameArabic(widget.surahNumber)}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.text_decrease),
            onPressed: () => setState(() {
              if (_fontSize > 16) _fontSize -= 2;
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
        padding: const EdgeInsets.all(18),
        children: [
          if (showBasmala)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Text(
                quran.basmala,
                textAlign: TextAlign.center,
                style: GoogleFonts.amiriQuran(
                  fontSize: _fontSize + 2,
                  color: widget.isDark ? mutedGold : primaryMaroon,
                ),
              ),
            ),
          ...List.generate(count, (i) {
            final v = i + 1;
            final verse =
                quran.getVerse(widget.surahNumber, v, verseEndSymbol: true);
            return InkWell(
              onLongPress: () => Share.share(
                '$verse\n[سورة ${quran.getSurahNameArabic(widget.surahNumber)}: $v]',
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  verse,
                  textAlign: TextAlign.justify,
                  style: GoogleFonts.amiriQuran(
                    fontSize: _fontSize,
                    height: 2.1,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
