class DhikrItem {
  final String text;
  final String fadl;
  final int target;

  const DhikrItem({
    required this.text,
    required this.fadl,
    required this.target,
  });
}

class DuaItem {
  final String id;
  final String title;
  final String text;
  final String category;
  final bool isCustom;

  const DuaItem({
    required this.id,
    required this.title,
    required this.text,
    required this.category,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'text': text,
        'category': category,
        'isCustom': isCustom,
      };

  factory DuaItem.fromJson(Map<String, dynamic> json) => DuaItem(
        id: json['id'] as String,
        title: json['title'] as String,
        text: json['text'] as String,
        category: json['category'] as String? ?? 'أدعيتي',
        isCustom: json['isCustom'] as bool? ?? true,
      );
}

class AppData {
  static const List<String> tasbihList = [
    'سبحان الله',
    'الحمد لله',
    'الله أكبر',
    'لا إله إلا الله',
    'أستغفر الله',
    'سبحان الله وبحمده',
    'لا حول ولا قوة إلا بالله',
    'اللهم صلّ على محمد',
  ];

  static const List<DhikrItem> morningAdhkar = [
    DhikrItem(
      text: 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      fadl: 'ذكر الصباح الجامع',
      target: 1,
    ),
    DhikrItem(
      text: 'اللَّهُمَّ أَنْتَ رَبِّي لا إِلَهَ إِلا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لا يَغْفِرُ الذُّنُوبَ إِلا أَنْتَ.',
      fadl: 'سيد الاستغفار — من قالها موقناً بها ومات من يومه دخل الجنة',
      target: 1,
    ),
    DhikrItem(
      text: 'بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.',
      fadl: 'لم يضره شيء بإذن الله',
      target: 3,
    ),
    DhikrItem(
      text: 'رَضِيتُ بِاللَّهِ رَبَّاً، وَبِالإِسْلاَمِ دِيناً، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيَّاً.',
      fadl: 'كان حقاً على الله أن يرضيه يوم القيامة',
      target: 3,
    ),
    DhikrItem(
      text: 'حَسْبِيَ اللَّهُ لا إِلَـهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
      fadl: 'كفاه الله ما أهمه من أمر الدنيا والآخرة',
      target: 7,
    ),
    DhikrItem(
      text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
      fadl: 'حطت خطاياه وإن كانت مثل زبد البحر',
      target: 100,
    ),
  ];

  static const List<DhikrItem> eveningAdhkar = [
    DhikrItem(
      text: 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      fadl: 'ذكر المساء الجامع',
      target: 1,
    ),
    DhikrItem(
      text: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
      fadl: 'حفظ من كل شر في الليل',
      target: 3,
    ),
    DhikrItem(
      text: 'بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.',
      fadl: 'لم يضره شيء بإذن الله',
      target: 3,
    ),
    DhikrItem(
      text: 'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.',
      fadl: 'من أذكار المساء الثابتة',
      target: 1,
    ),
    DhikrItem(
      text: 'حَسْبِيَ اللَّهُ لا إِلَـهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
      fadl: 'كفاه الله ما أهمه من أمر الدنيا والآخرة',
      target: 7,
    ),
  ];

  static const List<DuaItem> defaultDuas = [
    DuaItem(
      id: 'd1',
      title: 'دعاء جامع للخير',
      text: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.',
      category: 'أدعية قرآنية',
    ),
    DuaItem(
      id: 'd2',
      title: 'دعاء الهداية والرزق',
      text: 'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى.',
      category: 'أدعية نبوية',
    ),
    DuaItem(
      id: 'd3',
      title: 'دعاء تفريج الهم',
      text: 'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ.',
      category: 'أدعية قرآنية',
    ),
    DuaItem(
      id: 'd4',
      title: 'دعاء العفو والعافية',
      text: 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي.',
      category: 'أدعية نبوية',
    ),
    DuaItem(
      id: 'd5',
      title: 'دعاء صلاح الشأن كله',
      text: 'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.',
      category: 'أدعية نبوية',
    ),
  ];
}
