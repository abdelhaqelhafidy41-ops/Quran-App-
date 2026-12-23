import 'package:flutter/material.dart' show Icons, IconData;
import 'package:flutter/widgets.dart' show TextDirection;

import 'tables.dart';

/// سهم «التالي/الدخول» بحسب اتجاه الواجهة (يسار في العربية، يمين في غيرها).
IconData get iconForward => L10n.isAr ? Icons.chevron_left : Icons.chevron_right;

/// سهم «السابق».
IconData get iconBack => L10n.isAr ? Icons.chevron_right : Icons.chevron_left;

/// لغة واجهة التطبيق. النص العربي هو الأصل ومفتاح الترجمة؛ القرآن والأذكار
/// وأسماء السور والقرّاء بيانات تبقى كما هي ولا تُترجم.
class L10n {
  /// ar | en | fr
  static String lang = 'ar';

  /// null follows the interface language; otherwise this is the user's choice.
  static bool? arabicDigitsOverride;
  static bool get useArabicIndicDigits => arabicDigitsOverride ?? isAr;

  static bool get isAr => lang == 'ar';

  static TextDirection get dir =>
      isAr ? TextDirection.rtl : TextDirection.ltr;

  /// يبدّل شكل الأرقام فقط، مع إبقاء بقية النص وعلامات الترقيم كما هي.
  static String formatDigits(String value) {
    const western = '0123456789';
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    final useArabic = useArabicIndicDigits;
    return value.replaceAllMapped(RegExp(r'[0-9٠-٩]'), (match) {
      final char = match.group(0)!;
      final westernIndex = western.indexOf(char);
      final digit = westernIndex >= 0 ? westernIndex : arabicIndic.indexOf(char);
      if (digit < 0) return char;
      return useArabic ? arabicIndic[digit] : western[digit];
    });
  }

  /// اللغات المتاحة: الرمز ← اسمها بلغتها.
  static const Map<String, String> supported = {
    'ar': 'العربية',
    'en': 'English',
    'fr': 'Français',
  };
}

/// يترجم [ar] إلى لغة الواجهة الحالية. يرجع العربية إن لم توجد ترجمة.
/// عوّض المتغيرات بـ {name} داخل النص ثم مرّرها في [args].
String tr(String ar, [Map<String, Object>? args]) {
  var s = ar;
  if (!L10n.isAr) {
    final e = allTranslations[ar];
    if (e != null) s = L10n.lang == 'en' ? e.$1 : e.$2;
  }
  if (args != null) {
    args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  }
  return L10n.formatDigits(s);
}
