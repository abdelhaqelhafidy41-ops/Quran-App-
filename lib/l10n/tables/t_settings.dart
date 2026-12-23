/// صفحة الإعدادات.
const Map<String, (String, String)> tSettings = {
  'اللغة': ('Language', 'Langue'),
  'شكل الأرقام': ('Number format', 'Format des chiffres'),
  'أرقام عربية': ('Arabic', 'Arabe'),
  'أرقام إنجليزية': ('English', 'Occidentaux'),
  'تُترجم واجهة التطبيق فقط؛ القرآن والأذكار وأسماء السور والقرّاء تبقى كما هي.': (
    'Only the app interface is translated; the Quran, adhkar, surah and reciter names stay as they are.',
    'Seule l\'interface est traduite ; le Coran, les adhkar et les noms des sourates et des récitateurs restent inchangés.'
  ),
  'المظهر': ('Appearance', 'Apparence'),
  'فاتح': ('Light', 'Clair'),
  'داكن': ('Dark', 'Sombre'),
  'النظام': ('System', 'Système'),
  'خلفية ورقية للقراءة': ('Paper background for reading', 'Fond papier pour la lecture'),
  'لون دافئ مريح للعين (في المظهر الفاتح)': (
    'A warm, eye-friendly tint (light theme)',
    'Une teinte chaude et reposante (thème clair)'
  ),
  'القراءة': ('Reading', 'Lecture'),
  'حجم الخط: {n}': ('Font size: {n}', 'Taille du texte : {n}'),
  'تباعد الأسطر: {n}': ('Line spacing: {n}', 'Interligne : {n}'),
  'خط المصحف (أميري قرآن)': ('Mushaf font (Amiri Quran)', 'Police du Mushaf (Amiri Quran)'),
  'يعرض علامات الرسم العثماني بدقة. أوقفه لاستخدام خط النظام': (
    'Renders Uthmani script marks accurately. Turn off to use the system font',
    'Affiche fidèlement les signes du rasm ottoman. Désactivez pour la police système'
  ),
  'إخفاء التشكيل': ('Hide diacritics', 'Masquer les voyelles'),
  'عرض الآيات بدون حركات': ('Show verses without diacritics', 'Afficher les versets sans voyelles'),
  'إبقاء الشاشة مضاءة أثناء القراءة': (
    'Keep the screen on while reading',
    'Garder l\'écran allumé pendant la lecture'
  ),
  'تمنع انطفاء الشاشة وأنت في صفحة القراءة فقط': (
    'Prevents the screen from turning off on the reading page only',
    'Empêche l\'écran de s\'éteindre sur la page de lecture uniquement'
  ),
  'النسخ الاحتياطي': ('Backup', 'Sauvegarde'),
  'تصدير نسخة احتياطية': ('Export a backup', 'Exporter une sauvegarde'),
  'العلامات والتقدّم والإحصاءات والإعدادات في ملف تحفظه حيث تشاء': (
    'Bookmarks, progress, stats and settings in a file you save anywhere',
    'Favoris, progression, statistiques et réglages dans un fichier à enregistrer où vous voulez'
  ),
  'استيراد نسخة احتياطية': ('Import a backup', 'Importer une sauvegarde'),
  'اختر ملفًا سبق تصديره من هذا التطبيق': (
    'Choose a file previously exported from this app',
    'Choisissez un fichier déjà exporté depuis cette application'
  ),
  'تم حفظ النسخة الاحتياطية': ('Backup saved', 'Sauvegarde enregistrée'),
  'تعذّر حفظ الملف': ('Could not save the file', 'Impossible d\'enregistrer le fichier'),
  'استيراد نسخة احتياطية؟': ('Import a backup?', 'Importer une sauvegarde ?'),
  'ستحلّ بيانات النسخة (العلامات والتقدّم والإعدادات) محلّ ما يقابلها في بياناتك الحالية.': (
    'The backup data (bookmarks, progress, settings) will replace the matching data you have now.',
    'Les données de la sauvegarde (favoris, progression, réglages) remplaceront celles qui correspondent.'
  ),
  'استيراد': ('Import', 'Importer'),
  'تمت استعادة النسخة': ('Backup restored', 'Sauvegarde restaurée'),
  'تعذّرت قراءة الملف': ('Could not read the file', 'Impossible de lire le fichier'),
  'القارئ': ('Reciter', 'Récitateur'),
  'تشغيل السورة التالية تلقائيًا': ('Auto-play next surah', 'Lire automatiquement la sourate suivante'),
  'سرعة التلاوة': ('Recitation speed', 'Vitesse de récitation'),
  'البيانات': ('Data', 'Données'),
  'المصحف الكامل محمّل': ('Full Mushaf downloaded', 'Mushaf complet téléchargé'),
  'المصحف الكامل غير محمّل': ('Full Mushaf not downloaded', 'Mushaf complet non téléchargé'),
  'الرسم العثماني • ١١٤ سورة • ٦٢٣٦ آية': (
    'Uthmani script • 114 surahs • 6,236 verses',
    'Rasm ottoman • 114 sourates • 6 236 versets'
  ),
  'المتوفر حاليًا نماذج من السور القصيرة فقط.': (
    'Only samples of short surahs are available for now.',
    'Seuls quelques exemples de sourates courtes sont disponibles pour le moment.'
  ),
  'التفسير محمّل': ('Tafsir downloaded', 'Tafsir téléchargé'),
  'التفسير غير محمّل': ('Tafsir not downloaded', 'Tafsir non téléchargé'),
  'التفسير الميسر': ('Al-Tafsir Al-Muyassar', 'Al-Tafsir Al-Muyassar'),
  'مسح كل العلامات': ('Clear all bookmarks', 'Effacer tous les favoris'),
  'عدد العلامات: {n}': ('Bookmarks: {n}', 'Favoris : {n}'),
  'مسح كل العلامات؟': ('Clear all bookmarks?', 'Effacer tous les favoris ?'),
  'لا يمكن التراجع عن هذا الإجراء.': ('This cannot be undone.', 'Cette action est irréversible.'),
  'مسح': ('Clear', 'Effacer'),
  'استعادة إعدادات القراءة الافتراضية': (
    'Restore default reading settings',
    'Rétablir les réglages de lecture par défaut'
  ),
  'استعادة الإعدادات؟': ('Restore settings?', 'Rétablir les réglages ?'),
  'ستعود إعدادات المظهر والخط إلى قيمها الأولى.': (
    'Appearance and font settings will return to their defaults.',
    'Les réglages d\'apparence et de police reviendront à leurs valeurs initiales.'
  ),
  'استعادة': ('Restore', 'Rétablir'),
  'عن التطبيق': ('About', 'À propos'),
  'الإصدار 1.0.0\nنص المصحف والتفسير: api.alquran.cloud': (
    'Version 1.0.0\nQuran text and tafsir: api.alquran.cloud',
    'Version 1.0.0\nTexte du Coran et tafsir : api.alquran.cloud'
  ),
  '{n} ميغابايت': ('{n} MB', '{n} Mo'),
  'التلاوات المحمّلة': ('Downloaded recitations', 'Récitations téléchargées'),
  'اضغط لإدارة التنزيلات': ('Tap to manage downloads', 'Touchez pour gérer les téléchargements'),
  'حذف كل التلاوات المحمّلة؟': ('Delete all downloaded recitations?', 'Supprimer toutes les récitations téléchargées ?'),
  'سيُحذف كل ما نزّلته من تلاوات لجميع القرّاء.': (
    'Everything you downloaded for all reciters will be deleted.',
    'Tout ce que vous avez téléchargé pour tous les récitateurs sera supprimé.'
  ),
  'حذف الكل': ('Delete all', 'Tout supprimer'),
  'تخصيص التطبيق': ('App customization', 'Personnalisation de l’application'),
  'اختيار أيقونة التطبيق': ('Choose app icon', 'Choisir l’icône de l’application'),
  'الخصوصية والدعم': ('Privacy and support', 'Confidentialité et assistance'),
  'سياسة الخصوصية': ('Privacy policy', 'Politique de confidentialité'),
  'تعرّف على البيانات التي يستخدمها التطبيق وكيفية التحكم بها': ('Learn what data the app uses and how to control it', 'Découvrez les données utilisées et comment les contrôler'),
  'شروط الاستخدام': ('Terms of use', 'Conditions d’utilisation'),
  'معلومات مهمة حول استخدام التطبيق ومواقيت الصلاة': ('Important information about using the app and prayer times', 'Informations importantes sur l’utilisation et les horaires de prière'),
  'الدعم الفني': ('Technical support', 'Support technique'),
  'تواصل معنا عبر واتساب أو زر صفحة فيسبوك': ('Contact us on WhatsApp or visit our Facebook page', 'Contactez-nous sur WhatsApp ou visitez notre page Facebook'),
  'التفاسير المتاحة': ('Available tafsirs', 'Tafsirs disponibles'),
  'نزّل تفسيرًا ثم اختره مفضلًا. يعمل بعد التنزيل دون إنترنت.': (
    'Download a tafsir, then select it as your preferred edition. It works offline after download.',
    'Téléchargez un tafsir puis choisissez-le comme édition préférée. Il fonctionne hors ligne après le téléchargement.'
  ),
  'محمّل • {author}': ('Downloaded • {author}', 'Téléchargé • {author}'),
  'تنزيل التفسير': ('Download tafsir', 'Télécharger le tafsir'),
  'تُترجم واجهة التطبيق فقط؛ القرآن والأذكار ونصوص التسبيح وأسماء السور والقرّاء تبقى كما هي.': (
    'Only the app interface is translated; Quran text, adhkar, tasbih wording, surah names and reciter names remain unchanged.',
    'Seule l’interface est traduite ; le texte coranique, les adhkar, les formules de tasbih et les noms des sourates et des récitateurs restent inchangés.'
  ),
};
