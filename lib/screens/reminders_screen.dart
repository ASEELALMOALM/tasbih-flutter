import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RemindersScreen extends StatefulWidget {
  final bool isDark;
  const RemindersScreen({super.key, this.isDark = false});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  bool _enabled = false;
  int _intervalMinutes = 15;
  int _reminderType = 0; // 0: الصلاة على النبي، 1: أذكار متنوعة + الصلاة على النبي
  bool _quietHours = true;
  bool _fridayReminder = true;

  final FlutterTts _tts = FlutterTts();
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _initServices();
    _loadPrefs();
  }

  Future<void> _initServices() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _notifications.initialize(initSettings);
    await _tts.setLanguage('ar');
    await _tts.setSpeechRate(0.45);
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _enabled = prefs.getBool('rem_enabled') ?? false;
      _intervalMinutes = prefs.getInt('rem_interval') ?? 15;
      _reminderType = prefs.getInt('rem_type') ?? 0;
      _quietHours = prefs.getBool('rem_quiet') ?? true;
      _fridayReminder = prefs.getBool('rem_friday') ?? true;
    });
  }

  Future<void> _saveAndApply() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rem_enabled', _enabled);
    await prefs.setInt('rem_interval', _intervalMinutes);
    await prefs.setInt('rem_type', _reminderType);
    await prefs.setBool('rem_quiet', _quietHours);
    await prefs.setBool('rem_friday', _fridayReminder);

    await _notifications.cancel(100);
    if (_enabled) {
      final body = _reminderType == 0
          ? 'اللهم صلِّ وسلم على نبينا محمد ﷺ'
          : 'سبحان الله وبحمده، اللهم صلِّ على نبينا محمد ﷺ';
      try {
        await _notifications.periodicallyShow(
          100,
          'تذكير بالذكر',
          body,
          RepeatInterval.hourly,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'dhikr_reminders_channel',
              'تنبيهات الأذكار',
              channelDescription: 'تذكير دوري بالصلاة على النبي والأذكار',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (_) {}
    }
  }

  Future<void> _testVoice() async {
    final text = _reminderType == 0
        ? 'اللهم صل وسلم على نبينا محمد'
        : 'سبحان الله وبحمده، سبحان الله العظيم، اللهم صل وسلم على نبينا محمد';
    await _tts.speak(text);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final cardColor = dark ? const Color(0xFF2D1411) : Colors.white;
    final textColor = dark ? const Color(0xFFF5ECE9) : const Color(0xFF2B120F);
    final subTextColor = dark ? Colors.white70 : Colors.black54;
    const goldColor = Color(0xFFC59B6D);

    final intervals = [
      {'label': '15 دقيقة', 'value': 15},
      {'label': '30 دقيقة', 'value': 30},
      {'label': 'ساعة', 'value': 60},
      {'label': '3 ساعات', 'value': 180},
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: SwitchListTile(
            activeColor: goldColor,
            title: Text(
              'تفعيل التذكير الدوري',
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'إرسال تنبيه دوري بالصلاة على النبي ﷺ وذكر الله',
              style: TextStyle(color: subTextColor, fontSize: 13),
            ),
            value: _enabled,
            onChanged: (val) async {
              setState(() => _enabled = val);
              await _saveAndApply();
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تكرار التنبيه كل:',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: intervals.map((item) {
                    final val = item['value'] as int;
                    final label = item['label'] as String;
                    final selected = _intervalMinutes == val;
                    return ChoiceChip(
                      label: Text(
                        label,
                        style: TextStyle(
                          color: selected ? Colors.white : textColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      selected: selected,
                      selectedColor: primaryColor,
                      backgroundColor: dark
                          ? const Color(0xFF1A0A08)
                          : const Color(0xFFF7F1EF),
                      onSelected: (_) async {
                        setState(() => _intervalMinutes = val);
                        await _saveAndApply();
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                Text(
                  'نوع التذكير:',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                RadioListTile<int>(
                  activeColor: goldColor,
                  value: 0,
                  groupValue: _reminderType,
                  title: Text(
                    'الصلاة على النبي ﷺ',
                    style: TextStyle(color: textColor),
                  ),
                  onChanged: (val) async {
                    if (val == null) return;
                    setState(() => _reminderType = val);
                    await _saveAndApply();
                  },
                ),
                RadioListTile<int>(
                  activeColor: goldColor,
                  value: 1,
                  groupValue: _reminderType,
                  title: Text(
                    'أذكار متنوعة + الصلاة على النبي ﷺ',
                    style: TextStyle(color: textColor),
                  ),
                  onChanged: (val) async {
                    if (val == null) return;
                    setState(() => _reminderType = val);
                    await _saveAndApply();
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Column(
            children: [
              SwitchListTile(
                activeColor: goldColor,
                title: Text(
                  'ساعات الهدوء (11م - 5ص)',
                  style: TextStyle(color: textColor),
                ),
                value: _quietHours,
                onChanged: (val) async {
                  setState(() => _quietHours = val);
                  await _saveAndApply();
                },
              ),
              Divider(height: 1, color: subTextColor.withOpacity(0.2)),
              SwitchListTile(
                activeColor: goldColor,
                title: Text(
                  'تذكير خاص ليوم الجمعة',
                  style: TextStyle(color: textColor),
                ),
                value: _fridayReminder,
                onChanged: (val) async {
                  setState(() => _fridayReminder = val);
                  await _saveAndApply();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: _testVoice,
          icon: const Icon(Icons.volume_up),
          label: const Text(
            'تجربة التنبيه الصوتي الآن',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
