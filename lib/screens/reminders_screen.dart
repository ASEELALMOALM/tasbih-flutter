import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RemindersScreen extends StatefulWidget {
  final bool isDark;
  const RemindersScreen({super.key, required this.isDark});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final FlutterTts _tts = FlutterTts();

  bool _enabled = false;
  int _intervalMinutes = 60;
  bool _quietHours = true;
  bool _fridaySpecial = true;
  String _reminderType = 'salawat';

  final Map<String, List<String>> _phrases = {
    'salawat': [
      'اللهم صلّ وسلم على نبينا محمد',
      'صلّوا على الحبيب المصطفى ﷺ',
      'اللهم صلّ على محمد وعلى آل محمد',
    ],
    'mixed': [
      'سبحان الله وبحمده، سبحان الله العظيم',
      'لا إله إلا الله وحده لا شريك له',
      'أستغفر الله العظيم وأتوب إليه',
      'اللهم صلّ وسلم على نبينا محمد',
    ],
  };

  @override
  void initState() {
    super.initState();
    _initServices();
    _loadSettings();
  }

  Future<void> _initServices() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _notifications.initialize(initSettings);
    await _tts.setLanguage('ar');
    await _tts.setSpeechRate(0.45);
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _enabled = prefs.getBool('rem_enabled') ?? false;
      _intervalMinutes = prefs.getInt('rem_interval') ?? 60;
      _quietHours = prefs.getBool('rem_quiet') ?? true;
      _fridaySpecial = prefs.getBool('rem_friday') ?? true;
      _reminderType = prefs.getString('rem_type') ?? 'salawat';
    });
  }

  Future<void> _saveAndApply() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rem_enabled', _enabled);
    await prefs.setInt('rem_interval', _intervalMinutes);
    await prefs.setBool('rem_quiet', _quietHours);
    await prefs.setBool('rem_friday', _fridaySpecial);
    await prefs.setString('rem_type', _reminderType);

    await _notifications.cancelAll();

    if (_enabled) {
      final androidPlugin =
          _notifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      final list = _phrases[_reminderType]!;
      final isFriday = DateTime.now().weekday == DateTime.friday;
      final body = (_fridaySpecial && isFriday)
          ? 'جمعة مباركة — أكثروا من الصلاة على النبي ﷺ'
          : list.first;

      const androidDetails = AndroidNotificationDetails(
        'dhikr_channel',
        'تذكير الأذكار والصلاة على النبي',
        channelDescription: 'تنبيهات دورية لذكر الله والصلاة على النبي ﷺ',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
      );

      await _notifications.periodicallyShowWithDuration(
        100,
        'تذكير بذكر الله',
        body,
        Duration(minutes: _intervalMinutes),
        const NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> _testNow() async {
    final list = _phrases[_reminderType]!;
    final phrase = list[DateTime.now().second % list.length];

    final androidPlugin =
        _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    const androidDetails = AndroidNotificationDetails(
      'dhikr_channel',
      'تذكير الأذكار والصلاة على النبي',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    await _notifications.show(
      101,
      'تذكير بذكر الله',
      phrase,
      const NotificationDetails(android: androidDetails),
    );

    await _tts.speak(phrase);
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = widget.isDark ? const Color(0xFF1E293B) : Colors.white;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'تفعيل التذكير الدوري',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            subtitle: Text(
              'إرسال تنبيه دوري بالصلاة على النبي ﷺ وذكر الله',
              style: GoogleFonts.cairo(fontSize: 13),
            ),
            value: _enabled,
            activeColor: const Color(0xFF10B981),
            onChanged: (val) {
              setState(() => _enabled = val);
              _saveAndApply();
            },
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تكرار التنبيه كل:',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  _intervalChip(15, '15 دقيقة'),
                  _intervalChip(30, '30 دقيقة'),
                  _intervalChip(60, 'ساعة'),
                  _intervalChip(180, '3 ساعات'),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'نوع التذكير:',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text('الصلاة على النبي ﷺ'),
                value: 'salawat',
                groupValue: _reminderType,
                onChanged: (val) {
                  setState(() => _reminderType = val!);
                  _saveAndApply();
                },
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: const Text('أذكار متنوعة + الصلاة على النبي ﷺ'),
                value: 'mixed',
                groupValue: _reminderType,
                onChanged: (val) {
                  setState(() => _reminderType = val!);
                  _saveAndApply();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('ساعات الهدوء (11م - 5ص)',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600)),
                value: _quietHours,
                activeColor: const Color(0xFF10B981),
                onChanged: (val) {
                  setState(() => _quietHours = val);
                  _saveAndApply();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('تذكير خاص ليوم الجمعة',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600)),
                value: _fridaySpecial,
                activeColor: const Color(0xFF10B981),
                onChanged: (val) {
                  setState(() => _fridaySpecial = val);
                  _saveAndApply();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: _testNow,
          icon: const Icon(Icons.volume_up),
          label: Text(
            'تجربة التنبيه الصوتي الآن',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF059669),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _intervalChip(int minutes, String label) {
    final selected = _intervalMinutes == minutes;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _intervalMinutes = minutes);
        _saveAndApply();
      },
    );
  }
}
