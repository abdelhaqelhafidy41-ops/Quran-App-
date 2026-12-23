/// قرّاء التلاوة المضمّنون. ملفات السور من mp3quran.net، وتسجيل الآيات
/// المنفردة (للقرّاء المدعومين) من everyayah.com.
class Reciter {
  const Reciter(
    this.id,
    this.name,
    this.baseUrl, {
    this.ayahFolder,
    this.supportedSurahs,
    this.riwaya = 'حفص عن عاصم',
  });

  final String id;
  final String name;
  final String baseUrl;

  /// مجلد القارئ في everyayah.com؛ null = لا يتوفر له تسجيل آية آية.
  final String? ayahFolder;

  /// null يعني أن السور الـ114 متاحة؛ وإلا فهي قائمة السور المسجلة لهذا القارئ.
  final Set<int>? supportedSurahs;

  bool supportsSurah(int surah) =>
      supportedSurahs == null || supportedSurahs!.contains(surah);

  int get surahCount => supportedSurahs?.length ?? 114;

  String url(int surah) {
    final separator = baseUrl.endsWith('/') ? '' : '/';
    return '$baseUrl$separator${surah.toString().padLeft(3, '0')}.mp3';
  }

  bool get hasAyahMode => ayahFolder != null;

  /// الرواية التي أُدرجت بها هذه التلاوة.
  final String riwaya;

  /// بلد القارئ كما هو مصنّف في بيانات التطبيق.
  String get country => _reciterCountries[id] ?? 'غير محدد';

  /// رابط الآية [ayah] من السورة [surah] (SSSAAA.mp3).
  String ayahUrl(int surah, int ayah) =>
      'https://everyayah.com/data/$ayahFolder/'
      '${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';
}

const Map<String, String> _reciterCountries = {
  'afs': 'الكويت',
  'maher': 'السعودية',
  's_gmd': 'السعودية',
  'sds': 'السعودية',
  'husr': 'مصر',
  'minsh': 'مصر',
  'basit': 'مصر',
  'akdr': 'السعودية',
  'a_klb': 'السعودية',
  'jaman': 'السعودية',
  'bna': 'مصر',
  'mustafa': 'مصر',
  'tblawi': 'مصر',
  'jbrl': 'مصر',
  'ayyub': 'السعودية',
  'lhdan': 'السعودية',
  'rashad': 'فلسطين',
  'qht': 'السعودية',
  'jleel': 'السعودية',
  'a_majed': 'السعودية',
  'harthi': 'السعودية',
  'balilah': 'السعودية',
  'trabulsi': 'الكويت',
  'mrifai': 'الأردن',
  'zaml': 'السعودية',
  'khalf': 'السعودية',
  'yasser-dosari': 'السعودية',
  'nasser-qatami': 'السعودية',
  'saud-shuraim': 'السعودية',
  'ali-jaber': 'السعودية',
  'fares-abbad': 'اليمن',
  'abubakr-shatri': 'السعودية',
  'idrees-abkar': 'السعودية',
  'abdullah-basfar': 'السعودية',
  'salah-budair': 'السعودية',
  'salah-bukhatir': 'الإمارات',
  'khalifa-tunaiji': 'الإمارات',
  'muhammad-muhaisni': 'السعودية',
  'raad-kurdi': 'العراق',
  'abdullah-kamel': 'السعودية',
  'ali-hudhaifi': 'السعودية',
  'ahmad-ajmi': 'السعودية',
  'adel-rayyan': 'السعودية',
  'abdullah-khayyat': 'السعودية',
  'abdulwali-arkani': 'السعودية',
  'abdulaziz-ahmad': 'السعودية',
  'abdulaziz-zahrani': 'السعودية',
  'abdulrahman-oosi': 'السعودية',
  'mansour-salimi': 'السعودية',
  'ahmad-nufais': 'الكويت',
  'ahmad-naina': 'مصر',
  'tawfeeq-sayegh': 'إريتريا',
  'ibrahim-jormy': 'السعودية',
  'hani-rifai': 'السعودية',
  'salah-hashim': 'الكويت',
  'yahya-hawwa': 'سوريا',
  'yassen-jazairi': 'الجزائر',
  'laayoun-kouchi': 'المغرب',
  'rachid-belalia': 'الجزائر',
  'abdulrasheed-sufi-susi': 'الصومال',
  'omar-kazabri-warsh': 'المغرب',
  'dokali-alim-qalun': 'ليبيا',
  'fateh-zubair-duri': 'السودان',
};

const List<Reciter> reciters = [
  Reciter(
    'afs',
    'مشاري راشد العفاسي',
    'https://server8.mp3quran.net/afs',
    ayahFolder: 'Alafasy_128kbps',
  ),
  Reciter('maher', 'ماهر المعيقلي', 'https://server12.mp3quran.net/maher'),
  Reciter('s_gmd', 'سعد الغامدي', 'https://server7.mp3quran.net/s_gmd'),
  Reciter('sds', 'عبدالرحمن السديس', 'https://server11.mp3quran.net/sds'),
  Reciter(
    'husr',
    'محمود خليل الحصري',
    'https://server13.mp3quran.net/husr',
    ayahFolder: 'Husary_64kbps',
  ),
  Reciter(
    'minsh',
    'محمد صديق المنشاوي',
    'https://server10.mp3quran.net/minsh',
    ayahFolder: 'Minshawy_Murattal_128kbps',
  ),
  Reciter(
    'basit',
    'عبدالباسط عبدالصمد',
    'https://server7.mp3quran.net/basit',
    ayahFolder: 'Abdul_Basit_Murattal_64kbps',
  ),
  // قرّاء إضافيون: رواية حفص، مرتّل، السور الـ١١٤ كاملة.
  Reciter('akdr', 'إبراهيم الأخضر', 'https://server6.mp3quran.net/akdr'),
  Reciter('a_klb', 'عادل الكلباني', 'https://server8.mp3quran.net/a_klb'),
  Reciter('jaman', 'جمعان العصيمي', 'https://server6.mp3quran.net/jaman'),
  Reciter('bna', 'محمود علي البنا', 'https://server8.mp3quran.net/bna'),
  Reciter('mustafa', 'مصطفى إسماعيل', 'https://server8.mp3quran.net/mustafa'),
  Reciter(
    'tblawi',
    'محمد الطبلاوي',
    'https://server12.mp3quran.net/tblawi',
    ayahFolder: 'Mohammad_al_Tablaway_128kbps',
  ),
  Reciter('jbrl', 'محمد جبريل', 'https://server8.mp3quran.net/jbrl'),
  Reciter('ayyub', 'محمد أيوب', 'https://server8.mp3quran.net/ayyub'),
  Reciter('lhdan', 'محمد اللحيدان', 'https://server8.mp3quran.net/lhdan'),
  Reciter('rashad', 'محمد رشاد الشريف', 'https://server10.mp3quran.net/rashad'),
  Reciter('qht', 'خالد القحطاني', 'https://server10.mp3quran.net/qht'),
  Reciter('jleel', 'خالد الجليل', 'https://server10.mp3quran.net/jleel'),
  Reciter(
    'a_majed',
    'عبدالرحمن الماجد',
    'https://server10.mp3quran.net/a_majed',
  ),
  Reciter('harthi', 'معيض الحارثي', 'https://server8.mp3quran.net/harthi'),
  Reciter('balilah', 'بندر بليله', 'https://server6.mp3quran.net/balilah'),
  Reciter(
    'trabulsi',
    'أحمد الطرابلسي',
    'https://server10.mp3quran.net/trabulsi',
  ),
  Reciter('mrifai', 'محمود الرفاعي', 'https://server11.mp3quran.net/mrifai'),
  Reciter('zaml', 'ماجد الزامل', 'https://server9.mp3quran.net/zaml'),
  Reciter('khalf', 'عبدالله الخلف', 'https://server14.mp3quran.net/khalf'),

  // تلاوات إضافية موثقة في كتالوج MP3Quran؛ هذه الروابط تغطي السور الـ١١٤.
  Reciter(
    'yasser-dosari',
    'ياسر الدوسري',
    'https://server11.mp3quran.net/yasser/',
  ),
  Reciter('nasser-qatami', 'ناصر القطامي', 'https://server6.mp3quran.net/qtm/'),
  Reciter('saud-shuraim', 'سعود الشريم', 'https://server7.mp3quran.net/shur/'),
  Reciter('ali-jaber', 'علي جابر', 'https://server11.mp3quran.net/a_jbr/'),
  Reciter('fares-abbad', 'فارس عباد', 'https://server8.mp3quran.net/frs_a/'),
  Reciter(
    'abubakr-shatri',
    'أبو بكر الشاطري',
    'https://server11.mp3quran.net/shatri/',
  ),
  Reciter('idrees-abkar', 'إدريس أبكر', 'https://server6.mp3quran.net/abkr/'),
  Reciter(
    'abdullah-basfar',
    'عبدالله بصفر',
    'https://server6.mp3quran.net/bsfr/',
  ),
  Reciter('salah-budair', 'صلاح البدير', 'https://server6.mp3quran.net/s_bud/'),
  Reciter(
    'salah-bukhatir',
    'صلاح بوخاطر',
    'https://server8.mp3quran.net/bu_khtr/',
  ),
  Reciter(
    'khalifa-tunaiji',
    'خليفة الطنيجي',
    'https://server12.mp3quran.net/tnjy/',
  ),
  Reciter(
    'muhammad-muhaisni',
    'محمد المحيسني',
    'https://server11.mp3quran.net/mhsny/',
  ),
  Reciter(
    'raad-kurdi',
    'رعد محمد الكردي',
    'https://server6.mp3quran.net/kurdi/',
  ),
  Reciter(
    'abdullah-kamel',
    'عبدالله كامل',
    'https://server16.mp3quran.net/kamel/Rewayat-Hafs-A-n-Assem/',
  ),
  Reciter(
    'ali-hudhaifi',
    'علي بن عبدالرحمن الحذيفي',
    'https://server9.mp3quran.net/hthfi/',
  ),
  Reciter(
    'ahmad-ajmi',
    'أحمد بن علي العجمي',
    'https://server10.mp3quran.net/ajm/',
  ),
  Reciter('adel-rayyan', 'عادل ريان', 'https://server8.mp3quran.net/ryan/'),
  Reciter(
    'abdullah-khayyat',
    'عبدالله خياط',
    'https://server12.mp3quran.net/kyat/',
  ),
  Reciter(
    'abdulwali-arkani',
    'عبدالولي الأركاني',
    'https://server6.mp3quran.net/arkani/',
  ),
  Reciter(
    'abdulaziz-ahmad',
    'عبدالعزيز الأحمد',
    'https://server11.mp3quran.net/a_ahmed/',
  ),
  Reciter(
    'abdulaziz-zahrani',
    'عبدالعزيز الزهراني',
    'https://server9.mp3quran.net/zahrani/',
  ),
  Reciter(
    'abdulrahman-oosi',
    'عبدالرحمن العوسي',
    'https://server6.mp3quran.net/aloosi/',
  ),
  Reciter(
    'mansour-salimi',
    'منصور السالمي',
    'https://server14.mp3quran.net/mansor/',
  ),
  Reciter(
    'ahmad-nufais',
    'أحمد النفيس',
    'https://server16.mp3quran.net/nufais/Rewayat-Hafs-A-n-Assem/',
  ),
  Reciter(
    'ahmad-naina',
    'أحمد نعينع',
    'https://server11.mp3quran.net/ahmad_nu/',
  ),
  Reciter(
    'tawfeeq-sayegh',
    'توفيق الصايغ',
    'https://server6.mp3quran.net/twfeeq/',
  ),
  Reciter(
    'ibrahim-jormy',
    'إبراهيم الجرمي',
    'https://server11.mp3quran.net/jormy/',
  ),
  Reciter('hani-rifai', 'هاني الرفاعي', 'https://server8.mp3quran.net/hani/'),
  Reciter(
    'salah-hashim',
    'صلاح الهاشم',
    'https://server12.mp3quran.net/salah_hashim_m/',
  ),
  Reciter('yahya-hawwa', 'يحيى حوا', 'https://server12.mp3quran.net/yahya/'),

  // روايات غير حفص؛ فُحصت في فهرس MP3Quran كملفات كاملة للسور 001–114.
  Reciter('yassen-jazairi', 'ياسين الجزائري', 'https://server11.mp3quran.net/qari/', riwaya: 'ورش عن نافع'),
  Reciter('laayoun-kouchi', 'العيون الكوشي', 'https://server11.mp3quran.net/koshi/', riwaya: 'ورش عن نافع'),
  Reciter('rachid-belalia', 'رشيد بلعالية', 'https://server6.mp3quran.net/bl3/Rewayat-Warsh-A-n-Nafi/', riwaya: 'ورش عن نافع'),
  Reciter('abdulrasheed-sufi-susi', 'عبدالرشيد صوفي', 'https://server16.mp3quran.net/soufi/Rewayat-Assosi-A-n-Abi-Amr/', riwaya: 'السوسي عن أبي عمرو'),
  Reciter('omar-kazabri-warsh', 'عمر القزابري', 'https://server9.mp3quran.net/omar_warsh/', riwaya: 'ورش عن نافع'),
  Reciter('dokali-alim-qalun', 'الدوكالي محمد العالم', 'https://server7.mp3quran.net/dokali/', riwaya: 'قالون عن نافع'),
  Reciter('fateh-zubair-duri', 'الفاتح محمد الزبير', 'https://server6.mp3quran.net/fateh/', riwaya: 'الدوري عن أبي عمرو'),
];

Reciter reciterById(String id) =>
    reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);
