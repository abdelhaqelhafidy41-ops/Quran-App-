import 'tables/t_common.dart';
import 'tables/t_more.dart';
import 'tables/t_settings.dart';

/// كل جداول الترجمة مدموجة: النص العربي ← (الإنجليزية، الفرنسية).
/// لإضافة جدول جديد: أنشئ ملفًا في tables/ ثم أضفه هنا.
final Map<String, (String, String)> allTranslations = {
  ...tCommon,
  ...tMore,
  ...tSettings,
};
