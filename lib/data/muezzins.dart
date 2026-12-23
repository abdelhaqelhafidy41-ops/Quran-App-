/// مؤذّن يمكن معاينة أذانه وتحميله. الملفات غير مضمّنة في التطبيق؛ تُبثّ وتُحمَّل
/// عند الطلب من مستودع الأذانات المفتوح github.com/Kiwifu/adhan-mp3.
class Muezzin {
  const Muezzin(this.id, this.name, this.place, this.file);

  /// معرّف ثابت يُستخدم اسمًا للملف المحمَّل وللحفظ.
  final String id;
  final String name;
  final String place;

  /// اسم الملف في المستودع كما هو.
  final String file;

  /// رابط الملف المباشر (يُرمَّز المسار تلقائيًا).
  Uri get url => Uri(
        scheme: 'https',
        host: 'raw.githubusercontent.com',
        pathSegments: ['Kiwifu', 'adhan-mp3', 'main', file],
      );
}

const List<Muezzin> muezzins = [
  Muezzin('mala', 'علي بن أحمد ملا', 'الحرم المكي',
      'Ali_Ibn_Ahmad_Mala_1_-_Al_Haram_Al_Maki_(علي_بن_أحمد_ملا_-_الحرم_المكي).mp3'),
  Muezzin('madani', 'أذان الحرم المدني', 'المدينة المنورة',
      'Adhan_Al_Haram_Al_Madani_-_Al_Madinah_1_(أذان_الحرم_المدني_-_المدينة_المنورة).mp3'),
  Muezzin('aqsa', 'أذان المسجد الأقصى', 'القدس',
      'Adhan_Al_Aqsa_-_Jerusalem_(أذان_المسجد_الأقصى_-_القدس).mp3'),
  Muezzin('abdulbasit', 'عبد الباسط عبد الصمد', 'مصر',
      'Abdulbasit_Abdusamad_1_-_Egypt_(عبد_الباسط_عبد_الصمد_-_مصر).mp3'),
  Muezzin('nuinaa', 'أحمد نعينع', 'مصر',
      'Ahmed_Nuinaa_1_-_Egypt_(أحمد_نعينع_-_مصر).mp3'),
  Muezzin('amade', 'أحمد العمادي', 'قطر',
      'Ahmad_Al_Amade_1_-_Qatar_(أحمد_العمادي_-_قطر).mp3'),
  Muezzin('trablsy', 'أحمد الطرابلسي', 'الكويت',
      'Ahmd_At-Trablsy_1_(أحمد_الطرابلسي).mp3'),
  Muezzin('arake', 'عبدالرحمن العراقي', 'العراق',
      'Abdul_Rahman_Al_Arake_1_(عبدالرحمن_العراقي).mp3'),
  Muezzin('razaq', 'عبد الرزاق صالح', 'لبنان',
      'Abd_Alrazaq_Saleh_-_Lebanon_(عبد_الرزاق_صالح_-_لبنان).mp3'),
  Muezzin('surehi', 'عبدالمجيد السريحي', 'السعودية',
      'Abdul_Majid_Al_Surehi_1_(عبدالمجيد_السريحي).mp3'),
];

Muezzin? muezzinById(String id) {
  for (final m in muezzins) {
    if (m.id == id) return m;
  }
  return null;
}
