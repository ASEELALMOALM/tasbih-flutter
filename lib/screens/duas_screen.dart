import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/app_data.dart';
import '../widgets/share_card_sheet.dart';

class DuasScreen extends StatefulWidget {
  final bool isDark;
  const DuasScreen({super.key, this.isDark = false});

  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends State<DuasScreen> {
  List<DuaItem> _customDuas = [];
  Set<String> _favorites = {};
  int _filter = 0; // 0: الكل، 1: أدعيتي، 2: المفضلة
  double _fontSize = 17.0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final customRaw = prefs.getString('custom_duas');
    final favRaw = prefs.getStringList('dua_favorites') ?? [];

    List<DuaItem> loadedCustom = [];
    if (customRaw != null) {
      final decoded = jsonDecode(customRaw) as List<dynamic>;
      loadedCustom = decoded
          .map((e) => DuaItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    if (!mounted) return;
    setState(() {
      _customDuas = loadedCustom;
      _favorites = favRaw.toSet();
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
    await prefs.setStringList('dua_favorites', _favorites.toList());
  }

  void _showAddDuaDialog() {
    final titleCtrl = TextEditingController();
    final textCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة دعاء جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(hintText: 'عنوان الدعاء'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: textCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'نص الدعاء...'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final title = titleCtrl.text.trim();
              final text = textCtrl.text.trim();
              if (text.isEmpty) return;

              final item = DuaItem(
                id: 'c_${DateTime.now().millisecondsSinceEpoch}',
                title: title.isEmpty ? 'دعاء خاص' : title,
                text: text,
                category: 'أدعيتي',
                isCustom: true,
              );
              setState(() => _customDuas.insert(0, item));
              await _saveCustomDuas();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final cardColor = dark ? const Color(0xFF2D1411) : Colors.white;
    final textColor = dark ? const Color(0xFFF5ECE9) : const Color(0xFF2B120F);
    const goldColor = Color(0xFFC59B6D);

    final allDuas = [..._customDuas, ...AppData.defaultDuas];
    final filtered = allDuas.where((d) {
      if (_filter == 1) return d.isCustom;
      if (_filter == 2) return _favorites.contains(d.id);
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        onPressed: _showAddDuaDialog,
        icon: const Icon(Icons.add),
        label: const Text('إضافة دعاء'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(
              children: [
                _filterChip(0, 'الكل', primaryColor, textColor, dark),
                const SizedBox(width: 8),
                _filterChip(1, 'أدعيتي', primaryColor, textColor, dark),
                const SizedBox(width: 8),
                _filterChip(2, 'المفضلة', primaryColor, textColor, dark),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.text_decrease, size: 20),
                  onPressed: () => setState(() {
                    if (_fontSize > 14) _fontSize -= 2;
                  }),
                ),
                IconButton(
                  icon: const Icon(Icons.text_increase, size: 20),
                  onPressed: () => setState(() {
                    if (_fontSize < 26) _fontSize += 2;
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'لا توجد أدعية في هذا القسم حالياً',
                      style: TextStyle(color: textColor),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 84),
                    itemCount: filtered.length,
                    itemBuilder: (context, idx) {
                      final dua = filtered[idx];
                      final isFav = _favorites.contains(dua.id);
                      return Card(
                        color: cardColor,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      dua.title,
                                      style: const TextStyle(
                                        color: goldColor,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      isFav ? Icons.star : Icons.star_border,
                                      color: goldColor,
                                    ),
                                    onPressed: () => _toggleFavorite(dua.id),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                dua.text,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: _fontSize,
                                  height: 1.7,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.copy, size: 19),
                                    onPressed: () {
                                      Clipboard.setData(
                                          ClipboardData(text: dua.text));
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text('تم نسخ الدعاء'),
                                          duration: Duration(seconds: 1),
                                        ),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.share, size: 19),
                                    onPressed: () => ShareCardSheet.show(
                                      context,
                                      title: dua.title,
                                      body: dua.text,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (dua.isCustom)
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          color: Colors.redAccent),
                                      onPressed: () async {
                                        setState(() {
                                          _customDuas.removeWhere(
                                              (e) => e.id == dua.id);
                                        });
                                        await _saveCustomDuas();
                                      },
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
      ),
    );
  }

  Widget _filterChip(
    int index,
    String label,
    Color primaryColor,
    Color textColor,
    bool dark,
  ) {
    final selected = _filter == index;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : textColor,
          fontWeight: FontWeight.bold,
        ),
      ),
      selected: selected,
      selectedColor: primaryColor,
      backgroundColor:
          dark ? const Color(0xFF2D1411) : const Color(0xFFF7F1EF),
      onSelected: (_) => setState(() => _filter = index),
    );
  }
}
