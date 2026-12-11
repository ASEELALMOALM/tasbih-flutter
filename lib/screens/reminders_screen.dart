import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class RemindersScreen extends StatefulWidget {
  final bool isDark;
  const RemindersScreen({super.key, this.isDark = false});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  bool _enabled = false;
  int _intervalMinutes = 15;
  int _reminderType = 0;
  bool _quietHours = true;
  bool _fridayReminder = true;

  bool _monThuFasting = false;
  bool _whiteDaysFasting = false;
  bool _kahfFriday = false;

  bool _morningAdhkarNotif = false;
  bool _eveningAdhkarNotif = false;
  bool _khatmaNotif = false;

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
    try {
      tz.initializeTimeZones();
    } catch (_) {}
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _notifications.initialize(initSettings);
    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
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
      _monThuFasting = prefs.getBool('sunnah_mon_thu') ?? false;
      _whiteDaysFasting = prefs.getBool('sunnah_white_days') ?? false;
      _kahfFriday = prefs.getBool('sunnah_kahf') ?? false;
      _morningAdhkarNotif = prefs.getBool('notif_morning_adhkar') ?? false;
      _eveningAdhkarNotif = prefs.getBool('notif_evening_adhkar') ?? false;
      _khatmaNotif = prefs.getBool('notif_khatma') ?? false;
    });
  }

  tz.TZDateTime _nextDailyTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextWeekdayTime(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<void> _saveAndApply() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rem_enabled', _enabled);
    await prefs.setInt('rem_interval', _intervalMinutes);
    await prefs.setInt('rem_type', _reminderType);
    await prefs.setBool('rem_quiet', _quietHours);
    await prefs.setBool('rem_friday', _fridayReminder);
    await prefs.setBool('sunnah_mon_thu', _monThuFasting);
    await prefs.setBool('sunnah_white_days', _whiteDaysFasting);
    await prefs.setBool('sunnah_kahf', _kahfFriday);
    await prefs.setBool('notif_morning_adhkar', _morningAdhkarNotif);
    await prefs.setBool('notif_evening_adhkar', _eveningAdhkarNotif);
    await prefs.setBool('notif_khatma', _khatmaNotif);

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

    await _scheduleDailyAndSunnahNotifications();
  }

  Future<void> _scheduleDailyAndSunnahNotifications() async {
    for (int id = 301; id <= 325; id++) {
      await _notifications.cancel(id);
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'sunnah_channel',
        'منبه السنن والأذكار',
        channelDescription: 'تنبيهات الأذكار والورد القرآني والسنن',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    if (_morningAdhkarNotif) {
      try {
        await _notifications.zonedSchedule(
          320,
          'أذكار الصباح',
          'ابدأ يومك بذكر الله وتحصين نفسك بأذكار الصباح',
          _nextDailyTime(6, 30),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {}
    }

    if (_eveningAdhkarNotif) {
      try {
        await _notifications.zonedSchedule(
          321,
          'أذكار المساء',
          'حان موعد أذكار المساء، حصّن نفسك بذكر الله',
          _nextDailyTime(16, 30),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {}
    }

    if (_khatmaNotif) {
      try {
        await _notifications.zonedSchedule(
          322,
          'الورد القرآني اليومي',
          'لا تنسَ قراءة وردك اليومي من القرآن الكريم',
          _nextDailyTime(20, 30),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {}
    }

    if (_monThuFasting) {
      try {
        await _notifications.zonedSchedule(
          301,
          'تذكير بصيام الإثنين',
          'غداً الإثنين، نذكّرك بفضل صيام التطوع',
          _nextWeekdayTime(DateTime.sunday, 20, 0),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
        await _notifications.zonedSchedule(
          302,
          'تذكير بصيام الخميس',
          'غداً الخميس، تُرفع فيه الأعمال فأحب أن يُرفع عملي وأنا صائم',
          _nextWeekdayTime(DateTime.wednesday, 20, 0),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (_) {}
    }

    if (_kahfFriday) {
      try {
        await _notifications.zonedSchedule(
          303,
          'جمعة مباركة',
          'لا تنسَ قراءة سورة الكهف والإكثار من الصلاة على النبي ﷺ',
          _nextWeekdayTime(DateTime.friday, 9, 0),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } catch (_) {}
    }

    if (_whiteDaysFasting) {
      final now = DateTime.now();
      int scheduledCount = 0;
      for (int i = 0; i < 32 && scheduledCount < 3; i++) {
        final date = now.add(Duration(days: i));
        final hijri = HijriCalendar.fromDate(date);
        if (hijri.hDay == 12 || hijri.hDay == 13 || hijri.hDay == 14) {
          final targetTime = tz.TZDateTime(
            tz.local,
            date.year,
            date.month,
            date.day,
            20,
            0,
          );
          if (targetTime.isAfter(tz.TZDateTime.now(tz.local))) {
            try {
              await _notifications.zonedSchedule(
                310 + scheduledCount,
                'تذكير بصيام الأيام البيض',
                'غداً ${hijri.hDay + 1} ${hijri.longMonthName}، من الأيام البيض المباركة',
                targetTime,
                details,
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                uiLocalNotificationDateInterpretation:
                    UILocalNotificationDateInterpretation.absoluteTime,
              );
              scheduledCount++;
            } catch (_) {}
          }
        }
      }
    }
  }

  Future<void> _sendTestNotification() async {
    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _notifications.show(
      999,
      'تطبيق المسبحة والأذكار',
      'الإشعارات تعمل بنجاح! اللهم صلِّ وسلم على نبينا محمد ﷺ',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'test_channel',
          'إشعارات تجريبية',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'إشعارات الأذكار والورد اليومي',
                    style: TextStyle(
                      color: goldColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SwitchListTile(
                activeColor: goldColor,
                title: Text('تذكير أذكار الصباح',
                    style: TextStyle(color: textColor)),
                subtitle: Text('يومياً الساعة 6:30 صباحاً',
                    style: TextStyle(color: subTextColor, fontSize: 12)),
                value: _morningAdhkarNotif,
                onChanged: (val) async {
                  setState(() => _morningAdhkarNotif = val);
                  await _saveAndApply();
                },
              ),
              Divider(height: 1, color: subTextColor.withOpacity(0.15)),
              SwitchListTile(
                activeColor: goldColor,
                title: Text('تذكير أذكار المساء',
                    style: TextStyle(color: textColor)),
                subtitle: Text('يومياً الساعة 4:30 عصراً',
                    style: TextStyle(color: subTextColor, fontSize: 12)),
                value: _eveningAdhkarNotif,
                onChanged: (val) async {
                  setState(() => _eveningAdhkarNotif = val);
                  await _saveAndApply();
                },
              ),
              Divider(height: 1, color: subTextColor.withOpacity(0.15)),
              SwitchListTile(
                activeColor: goldColor,
                title: Text('تذكير الورد القرآني',
                    style: TextStyle(color: textColor)),
                subtitle: Text('يومياً الساعة 8:30 مساءً',
                    style: TextStyle(color: subTextColor, fontSize: 12)),
                value: _khatmaNotif,
                onChanged: (val) async {
                  setState(() => _khatmaNotif = val);
                  await _saveAndApply();
                },
              ),
            ],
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
                  title: Text('الصلاة على النبي ﷺ',
                      style: TextStyle(color: textColor)),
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
                  title: Text('أذكار متنوعة + الصلاة على النبي ﷺ',
                      style: TextStyle(color: textColor)),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'منبّه السنن والصيام',
                    style: TextStyle(
                      color: goldColor,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SwitchListTile(
                activeColor: goldColor,
                title: Text('صيام الإثنين والخميس',
                    style: TextStyle(color: textColor)),
                subtitle: Text('تنبيه مساء الأحد والأربعاء الساعة 8:00 م',
                    style: TextStyle(color: subTextColor, fontSize: 12)),
                value: _monThuFasting,
                onChanged: (val) async {
                  setState(() => _monThuFasting = val);
                  await _saveAndApply();
                },
              ),
              Divider(height: 1, color: subTextColor.withOpacity(0.15)),
              SwitchListTile(
                activeColor: goldColor,
                title: Text('صيام الأيام البيض (13-14-15 هـ)',
                    style: TextStyle(color: textColor)),
                subtitle: Text('تنبيه تلقائي حسب التقويم الهجري',
                    style: TextStyle(color: subTextColor, fontSize: 12)),
                value: _whiteDaysFasting,
                onChanged: (val) async {
                  setState(() => _whiteDaysFasting = val);
                  await _saveAndApply();
                },
              ),
              Divider(height: 1, color: subTextColor.withOpacity(0.15)),
              SwitchListTile(
                activeColor: goldColor,
                title: Text('سورة الكهف يوم الجمعة',
                    style: TextStyle(color: textColor)),
                subtitle: Text('تنبيه كل جمعة الساعة 9:00 صباحاً',
                    style: TextStyle(color: subTextColor, fontSize: 12)),
                value: _kahfFriday,
                onChanged: (val) async {
                  setState(() => _kahfFriday = val);
                  await _saveAndApply();
                },
              ),
            ],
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
                title: Text('ساعات الهدوء (11م - 5ص)',
                    style: TextStyle(color: textColor)),
                value: _quietHours,
                onChanged: (val) async {
                  setState(() => _quietHours = val);
                  await _saveAndApply();
                },
              ),
              Divider(height: 1, color: subTextColor.withOpacity(0.15)),
              SwitchListTile(
                activeColor: goldColor,
                title: Text('تذكير خاص ليوم الجمعة',
                    style: TextStyle(color: textColor)),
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
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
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
                  'تجربة الصوت',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: goldColor,
                  foregroundColor: const Color(0xFF1A0A08),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _sendTestNotification,
                icon: const Icon(Icons.notifications_active),
                label: const Text(
                  'تجربة الإشعار الآن',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
