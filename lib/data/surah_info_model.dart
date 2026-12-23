import '../l10n/l10n.dart';

/// معلومات تفسيرية موجزة؛ ليست نصًا قرآنيًا.
class SurahInfoText {
  const SurahInfoText({required this.ar, required this.en, required this.fr});
  final String ar;
  final String en;
  final String fr;
  String get localized => L10n.lang == 'en' ? en : (L10n.lang == 'fr' ? fr : ar);
}

class SurahInfo {
  const SurahInfo({required this.nameReason, required this.revelationContext, this.specificAsbab});
  final SurahInfoText nameReason;
  final SurahInfoText revelationContext;
  final SurahInfoText? specificAsbab;
}

const String surahInfoSourceAr = 'ملخص مترجم عن معلومات السور في Quran.com، المنسوبة إلى تفهيم القرآن لأبي الأعلى المودودي (المصدر الأصلي إنجليزي). نسبة الروايات إلى هذا المرجع لا تعني اتفاق جميع أهل العلم على ثبوتها.';
const String surahInfoSourceEn = 'Translated summary based on Quran.com chapter information attributed to Abul A’la Maududi’s Tafhim al-Qur’an (original source in English). Attribution does not imply that every reported occasion is accepted by all scholars.';
const String surahInfoSourceFr = 'Résumé traduit des informations de sourate de Quran.com attribuées au Tafhim al-Qur’an d’Abul A’la Maududi (source originale en anglais). Cette attribution ne signifie pas que toutes les circonstances rapportées soient reconnues par tous les savants.';
String get surahInfoSource => L10n.lang == 'en' ? surahInfoSourceEn : (L10n.lang == 'fr' ? surahInfoSourceFr : surahInfoSourceAr);
