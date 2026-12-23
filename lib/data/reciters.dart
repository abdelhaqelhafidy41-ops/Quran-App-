/// قرّاء التلاوة. ملفات السور الكاملة من خوادم mp3quran.net، والتلاوة آية آية
/// (للقرّاء الذين لهم تسجيل مقسّم) من everyayah.com.
class Reciter {
  const Reciter(this.id, this.name, this.baseUrl, {this.ayahFolder});

  final String id;
  final String name;
  final String baseUrl;

  /// مجلد القارئ في everyayah.com؛ null = لا يتوفر له تسجيل آية آية.
  final String? ayahFolder;

  String url(int surah) => '$baseUrl/${surah.toString().padLeft(3, '0')}.mp3';

  bool get hasAyahMode => ayahFolder != null;

  /// رابط الآية [ayah] من السورة [surah] (SSSAAA.mp3).
  String ayahUrl(int surah, int ayah) =>
      'https://everyayah.com/data/$ayahFolder/'
      '${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';
}

const List<Reciter> reciters = [
  Reciter('afs', 'مشاري راشد العفاسي', 'https://server8.mp3quran.net/afs',
      ayahFolder: 'Alafasy_128kbps'),
  Reciter('maher', 'ماهر المعيقلي', 'https://server12.mp3quran.net/maher'),
  Reciter('s_gmd', 'سعد الغامدي', 'https://server7.mp3quran.net/s_gmd'),
  Reciter('sds', 'عبدالرحمن السديس', 'https://server11.mp3quran.net/sds'),
  Reciter('husr', 'محمود خليل الحصري', 'https://server13.mp3quran.net/husr',
      ayahFolder: 'Husary_64kbps'),
  Reciter('minsh', 'محمد صديق المنشاوي', 'https://server10.mp3quran.net/minsh',
      ayahFolder: 'Minshawy_Murattal_128kbps'),
  Reciter('basit', 'عبدالباسط عبدالصمد', 'https://server7.mp3quran.net/basit',
      ayahFolder: 'Abdul_Basit_Murattal_64kbps'),
  // قرّاء إضافيون: رواية حفص، مرتّل، السور الـ١١٤ كاملة.
  Reciter('akdr', 'إبراهيم الأخضر', 'https://server6.mp3quran.net/akdr'),
  Reciter('a_klb', 'عادل الكلباني', 'https://server8.mp3quran.net/a_klb'),
  Reciter('jaman', 'جمعان العصيمي', 'https://server6.mp3quran.net/jaman'),
  Reciter('bna', 'محمود علي البنا', 'https://server8.mp3quran.net/bna'),
  Reciter('mustafa', 'مصطفى إسماعيل', 'https://server8.mp3quran.net/mustafa'),
  Reciter('tblawi', 'محمد الطبلاوي', 'https://server12.mp3quran.net/tblawi',
      ayahFolder: 'Mohammad_al_Tablaway_128kbps'),
  Reciter('jbrl', 'محمد جبريل', 'https://server8.mp3quran.net/jbrl'),
  Reciter('ayyub', 'محمد أيوب', 'https://server8.mp3quran.net/ayyub'),
  Reciter('lhdan', 'محمد اللحيدان', 'https://server8.mp3quran.net/lhdan'),
  Reciter('rashad', 'محمد رشاد الشريف', 'https://server10.mp3quran.net/rashad'),
  Reciter('qht', 'خالد القحطاني', 'https://server10.mp3quran.net/qht'),
  Reciter('jleel', 'خالد الجليل', 'https://server10.mp3quran.net/jleel'),
  Reciter('a_majed', 'عبدالرحمن الماجد', 'https://server10.mp3quran.net/a_majed'),
  Reciter('harthi', 'معيض الحارثي', 'https://server8.mp3quran.net/harthi'),
  Reciter('balilah', 'بندر بليله', 'https://server6.mp3quran.net/balilah'),
  Reciter('trabulsi', 'أحمد الطرابلسي', 'https://server10.mp3quran.net/trabulsi'),
  Reciter('mrifai', 'محمود الرفاعي', 'https://server11.mp3quran.net/mrifai'),
  Reciter('zaml', 'ماجد الزامل', 'https://server9.mp3quran.net/zaml'),
  Reciter('khalf', 'عبدالله الخلف', 'https://server14.mp3quran.net/khalf'),
];

Reciter reciterById(String id) =>
    reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);
