import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/app_platform_service.dart';

/// صفحات الخصوصية وشروط الاستخدام والدعم الفني.
enum LegalInfoKind { privacy, terms, support }

class LegalInfoPage extends StatelessWidget {
  const LegalInfoPage({super.key, required this.kind});

  final LegalInfoKind kind;

  String _text(String ar, String en, String fr) {
    final value = switch (L10n.lang) {
      'en' => en,
      'fr' => fr,
      _ => ar,
    };
    return L10n.formatDigits(value);
  }

  List<(String, String)> _sections() {
    switch (kind) {
      case LegalInfoKind.privacy:
        return [
          (
            _text('البيانات التي يستخدمها التطبيق', 'Data used by the app', 'Données utilisées par l’application'),
            _text(
              'لا يتطلب التطبيق إنشاء حساب. تُحفظ تفضيلاتك وعلاماتك وتقدم القراءة والتلاوات أو التفاسير التي تنزّلها في مساحة التطبيق على جهازك. ويمكنك تصدير نسخة احتياطية يدويًا إلى مكان تختاره.',
              'The app does not require an account. Your preferences, bookmarks, reading progress, and downloaded recitations or tafsirs are stored in the app’s private storage on your device. You may manually export a backup to a location you choose.',
              'L’application ne nécessite pas de compte. Vos préférences, favoris, progression de lecture et récitations ou tafsirs téléchargés sont conservés dans l’espace privé de l’application sur votre appareil. Vous pouvez exporter manuellement une sauvegarde vers l’emplacement de votre choix.'
            ),
          ),
          (
            _text('الموقع الجغرافي', 'Location', 'Localisation'),
            _text(
              'لا يُطلب إذن الموقع إلا عند استخدام تحديد الموقع. تُستخدم الإحداثيات لحساب مواقيت الصلاة والقبلة. وعند تحديد الموقع تلقائيًا، تُرسل الإحداثيات إلى خدمة BigDataCloud لتحويلها إلى اسم مدينة وبلد؛ وإذا تعذّر الاتصال تُستخدم قائمة المدن المضمّنة. يمكنك رفض الإذن واختيار مدينة أو إدخال الإحداثيات يدويًا.',
              'Location permission is requested only when you use location detection. Coordinates are used for prayer-time and Qibla calculations. When automatic location is used, coordinates are sent to BigDataCloud to resolve a city and country name; if unavailable, the app falls back to its built-in city list. You may deny permission and choose a city or enter coordinates manually.',
              'L’autorisation de localisation n’est demandée que lorsque vous utilisez la détection de position. Les coordonnées servent au calcul des horaires de prière et de la Qibla. En mode automatique, elles sont envoyées à BigDataCloud afin d’obtenir le nom de la ville et du pays ; en cas d’indisponibilité, l’application utilise sa liste de villes intégrée. Vous pouvez refuser l’autorisation et choisir une ville ou saisir les coordonnées manuellement.'
            ),
          ),
          (
            _text('الاتصال بخدمات خارجية', 'Third-party services', 'Services tiers'),
            _text(
              'عند تنزيل نص القرآن أو التفاسير، يتصل التطبيق بخدمة api.alquran.cloud. وتُحمّل التلاوات من خوادم مزودي الصوت المرتبطة بالقارئ. وقد تتلقى هذه الخدمات بيانات الاتصال المعتادة مثل عنوان الشبكة وطلبات المحتوى وفق سياساتها. كما أن استخدام روابط فيسبوك أو واتساب ينقلك إلى خدمات تابعة لجهات خارجية وتخضع بياناتك لسياساتها.',
              'When you download Quran text or tafsirs, the app connects to api.alquran.cloud. Recitations are served from the audio providers associated with each reciter. These services may receive ordinary connection information, such as your network address and content requests, under their own policies. Facebook and WhatsApp links open third-party services governed by their respective policies.',
              'Lors du téléchargement du texte coranique ou d’un tafsir, l’application se connecte à api.alquran.cloud. Les récitations proviennent des serveurs des fournisseurs audio associés à chaque récitant. Ces services peuvent recevoir des informations de connexion habituelles, telles que votre adresse réseau et vos demandes de contenu, selon leurs propres politiques. Les liens Facebook et WhatsApp ouvrent des services tiers soumis à leurs politiques respectives.'
            ),
          ),
          (
            _text('التحكم والحذف', 'Your choices and deletion', 'Vos choix et la suppression'),
            _text(
              'يمكنك تعطيل أذونات الموقع والإشعارات من إعدادات الجهاز. حذف بيانات التطبيق أو إزالته يمحو البيانات المحلية، لكنه لا يحذف نسخة احتياطية سبق أن صدّرتها ولا البيانات التي تحتفظ بها الخدمات الخارجية. لا تُرسل معلومات إلى الدعم إلا إذا بادرت بإرسالها بنفسك.',
              'You can revoke location or notification permissions in your device settings. Clearing app data or uninstalling the app removes local data, but not backups you exported or information retained by third-party services. Support receives information only if you choose to send it.',
              'Vous pouvez retirer les autorisations de localisation ou de notifications dans les réglages de votre appareil. L’effacement des données ou la désinstallation supprime les données locales, mais pas les sauvegardes exportées ni les données conservées par des services tiers. Le support ne reçoit des informations que si vous choisissez de les lui envoyer.'
            ),
          ),
        ];
      case LegalInfoKind.terms:
        return [
          (
            _text('استخدام التطبيق', 'Use of the app', 'Utilisation de l’application'),
            _text(
              'يوفّر التطبيق أدوات للقراءة والاستماع والأذكار والقبلة ومواقيت الصلاة. استخدمه استخدامًا مشروعًا، وتحقق من صلاحية المحتوى والخدمات الخارجية في بلدك. لا يجوز استخدام التطبيق للإضرار بالآخرين أو تعطيل الخدمات.',
              'The app provides tools for reading, listening, adhkar, Qibla direction, and prayer times. Use it lawfully and verify that content and third-party services are available in your country. Do not use the app to harm others or disrupt services.',
              'L’application propose des outils de lecture, d’écoute, d’adhkar, d’orientation de la Qibla et d’horaires de prière. Utilisez-la conformément à la loi et vérifiez la disponibilité des contenus et services tiers dans votre pays. N’utilisez pas l’application pour nuire à autrui ou perturber les services.'
            ),
          ),
          (
            _text('المواقيت والمعلومات', 'Prayer times and information', 'Horaires et informations'),
            _text(
              'مواقيت الصلاة والحسابات المعروضة تقديرية وتعتمد على الموقع وطريقة الحساب والإعدادات التي تختارها، وقد تختلف عن التقويم الرسمي أو إعلان الجهات المحلية. راجع مسجدك أو الجهة المختصة، خصوصًا للصلاة والصيام. التطبيق لا يُغني عن سؤال أهل العلم في المسائل الشرعية.',
              'Prayer times and calculations are estimates based on your location, selected calculation method, and settings. They may differ from official local timetables or announcements. Check with your mosque or local authority, especially for prayer and fasting. The app is not a substitute for qualified religious guidance.',
              'Les horaires et calculs de prière sont indicatifs et dépendent de votre position, de la méthode choisie et des réglages. Ils peuvent différer des horaires officiels ou des annonces locales. Vérifiez auprès de votre mosquée ou des autorités compétentes, notamment pour la prière et le jeûne. L’application ne remplace pas l’avis d’une personne qualifiée en matière religieuse.'
            ),
          ),
          (
            _text('المحتوى والخدمات الخارجية', 'Content and third-party services', 'Contenus et services tiers'),
            _text(
              'قد يعتمد التطبيق على محتوى أو خدمات يقدمها مزودون آخرون. تبقى حقوق تلك المواد لأصحابها، وقد تتغير إتاحتها أو دقتها أو شروط استخدامها. يخضع فتح فيسبوك وواتساب لشروط وسياسات تلك المنصات.',
              'The app may rely on content or services provided by others. Rights to those materials remain with their respective owners, and availability, accuracy, or terms may change. Opening Facebook or WhatsApp is subject to those platforms’ terms and policies.',
              'L’application peut dépendre de contenus ou services fournis par des tiers. Les droits sur ces éléments restent à leurs propriétaires et leur disponibilité, exactitude ou conditions peuvent évoluer. L’accès à Facebook ou WhatsApp est soumis aux conditions et politiques de ces plateformes.'
            ),
          ),
          (
            _text('التحديثات والمسؤولية', 'Updates and responsibility', 'Mises à jour et responsabilité'),
            _text(
              'قد تتغير خصائص التطبيق أو هذه الشروط مع التحديثات. يُقدّم التطبيق كما هو، ولا يمكن ضمان توافره دون انقطاع أو خلوّه من الأخطاء أو استمرار خدمات الأطراف الخارجية. استمرارك في استخدام التطبيق بعد تحديث الشروط يعني اطلاعك على النسخة المعروضة داخل التطبيق.',
              'App features and these terms may change with updates. The app is provided as is; uninterrupted availability, error-free operation, or continued availability of third-party services cannot be guaranteed. Continued use after terms are updated means you have had the opportunity to review the version shown in the app.',
              'Les fonctionnalités et les présentes conditions peuvent évoluer lors des mises à jour. L’application est fournie en l’état ; sa disponibilité sans interruption, son fonctionnement sans erreur ou la continuité des services tiers ne peuvent être garantis. En continuant à utiliser l’application après une mise à jour des conditions, vous avez la possibilité de consulter la version affichée dans l’application.'
            ),
          ),
        ];
      case LegalInfoKind.support:
        return [
          (
            _text('يسعدنا مساعدتك', 'We are here to help', 'Nous sommes là pour vous aider'),
            _text(
              'للدعم الفني أو للإبلاغ عن مشكلة، تواصل معنا عبر واتساب. لتسهيل معالجة طلبك، اذكر طراز الجهاز وإصدار Android وإصدار التطبيق، واشرح الخطوات التي أدت إلى المشكلة. لا ترسل كلمات مرور أو معلومات حساسة.',
              'For technical support or to report an issue, contact us on WhatsApp. To help us investigate, include your device model, Android version, app version, and steps to reproduce the issue. Do not send passwords or sensitive information.',
              'Pour obtenir de l’aide ou signaler un problème, contactez-nous sur WhatsApp. Pour faciliter l’analyse, indiquez le modèle de votre appareil, la version d’Android, celle de l’application et les étapes permettant de reproduire le problème. N’envoyez pas de mots de passe ni d’informations sensibles.'
            ),
          ),
          (
            _text('التواصل الاجتماعي', 'Social media', 'Réseaux sociaux'),
            _text(
              'يمكنك زيارة صفحة التطبيق على فيسبوك. ستُفتح الروابط في التطبيق المناسب على جهازك أو في المتصفح.',
              'You can visit the app’s Facebook page. Links open in the appropriate app on your device or in a browser.',
              'Vous pouvez visiter la page Facebook de l’application. Les liens s’ouvrent dans l’application correspondante ou dans un navigateur.'
            ),
          ),
        ];
    }
  }

  String get _title => switch (kind) {
        LegalInfoKind.privacy => _text('سياسة الخصوصية', 'Privacy policy', 'Politique de confidentialité'),
        LegalInfoKind.terms => _text('شروط الاستخدام', 'Terms of use', 'Conditions d’utilisation'),
        LegalInfoKind.support => _text('الدعم الفني', 'Technical support', 'Support technique'),
      };

  Future<void> _openLink(BuildContext context, Uri uri) async {
    final opened = await AppPlatformService.openExternal(uri);
    if (!context.mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_text('تعذّر فتح الرابط. تحقق من اتصالك بالإنترنت.', 'Could not open the link. Check your internet connection.', 'Impossible d’ouvrir le lien. Vérifiez votre connexion Internet.')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sections = _sections();
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 28 + MediaQuery.paddingOf(context).bottom),
        children: [
          if (kind == LegalInfoKind.support)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Icon(Icons.support_agent_rounded, size: 34, color: cs.onPrimaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _text('نحن هنا لمساعدتك في استخدام التطبيق', 'We can help with questions about the app', 'Nous pouvons vous aider à utiliser l’application'),
                      style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          for (final section in sections) ...[
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              color: cs.surfaceContainerLow,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.$1, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(section.$2, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.55)),
                  ],
                ),
              ),
            ),
          ],
          if (kind == LegalInfoKind.support) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _openLink(
                context,
                Uri.https('wa.me', '/212722287867', {
                  'text': _text('السلام عليكم، أحتاج إلى مساعدة فنية في تطبيق القرآن الكريم.', 'Hello, I need technical support for the Quran app.', 'Bonjour, j’ai besoin d’aide technique pour l’application Coran.'),
                }),
              ),
              icon: const Icon(Icons.chat_rounded),
              label: Text(_text('تواصل عبر واتساب • +212 722-287867', 'Contact on WhatsApp • +212 722-287867', 'Contacter sur WhatsApp • +212 722-287867')),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _openLink(
                context,
                Uri.parse('https://www.facebook.com/nwr.ly.nwr.981889'),
              ),
              icon: const Icon(Icons.facebook),
              label: Text(_text('صفحة التطبيق على فيسبوك', 'App Facebook page', 'Page Facebook de l’application')),
            ),
          ],
        ],
      ),
    );
  }
}
