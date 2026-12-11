import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/app_data.dart';

class DuasScreen extends StatefulWidget {
  final bool isDark;
  const DuasScreen({super.key, required this.isDark});

  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends State<DuasScreen> {
  List<DuaItem> _customDuas = [];
  Set<String> _favorites = {};
  String _filter = 'الكل';

  @override
  void initState() {
    super.initState();
    _loadDuas();
  }

  Future<void> _loadDuas() async {
    final prefs = await SharedPreferences.getInstance();
    final customJson = prefs.getString('custom_duas');
    final favList = prefs.getStringList('fav_duas') ?? [];
    setState(() {
      _favorites = favList.toSet();
      if (customJson != null) {
        final List decoded = jsonDecode(customJson);
        _customDuas = decoded.map((e) => DuaItem.fromJson(e)).toList();
      }
    });
  }

  Future<void> _saveCustomDuas() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_customDuas.map((e) => e.toJson()).toList());
    await prefs.setString('custom_duas', encoded);
  }

  Future<void> _toggleFavorite(String id) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
    });
    await prefs.setStringList('fav_duas', _favorites.toList());
  }

  void _showAddDialog() {
    final titleCtrl = TextEditingController();
    final textCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('إضافة دعاء جديد', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'عنوان الدعاء',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'نص الدعاء',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                if (textCtrl.text.trim().isEmpty) return;
                final item = DuaItem(
                  id: 'c_${DateTime.now().millisecondsSinceEpoch}',
                  title: titleCtrl.text.trim().isEmpty
                      ? 'دعاء خاص'
                      : titleCtrl.text.trim(),
                  text: textCtrl.text.trim(),
                  category: 'أدعيتي',
                  isCustom: true,
                );
                setState(() => _customDuas.insert(0, item));
                _saveCustomDuas();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allDuas = [..._customDuas, ...AppData.defaultDuas];
    final filtered = allDuas.where((d) {
      if (_filter == 'المفضلة') return _favorites.contains(d.id);
      if (_filter == 'أدعيتي') return d.isCustom;
      return true;
    }).toList();

    final cardColor = widget.isDark ? const Color(0xFF1E293B) : Colors.white;

    return Scaffold(
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: ['الكل', 'أدعيتي', 'المفضلة'].map((cat) {
                final selected = _filter == cat;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => setState(() => _filter = cat),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'لا توجد أدعية في هذا القسم بعد',
                      style: GoogleFonts.cairo(fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final dua = filtered[index];
                      final isFav = _favorites.contains(dua.id);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  dua.title,
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: const Color(0xFF10B981),
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        isFav ? Icons.star : Icons.star_border,
                                        color: isFav ? Colors.amber : null,
                                      ),
                                      onPressed: () => _toggleFavorite(dua.id),
                                    ),
                                    if (dua.isCustom)
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            color: Colors.redAccent),
                                        onPressed: () {
                                          setState(() => _customDuas
                                              .removeWhere((e) => e.id == dua.id));
                                          _saveCustomDuas();
                                        },
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            Text(
                              dua.text,
                              style: GoogleFonts.cairo(fontSize: 17, height: 1.7),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                icon: const Icon(Icons.copy, size: 20),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: dua.text));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('تم نسخ الدعاء'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        backgroundColor: const Color(0xFF059669),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text('إضافة دعاء', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
