/// Tafsir editions published by AlQuran Cloud's official tafsir edition list.
/// Each edition is downloaded independently and cached for offline use.
class TafsirEdition {
  const TafsirEdition(this.id, this.name, this.author);

  final String id;
  final String name;
  final String author;
}

const defaultTafsirId = 'ar.muyassar';

const availableTafsirs = <TafsirEdition>[
  TafsirEdition('ar.muyassar', 'التفسير الميسر', 'مجمع الملك فهد'),
  TafsirEdition('ar.jalalayn', 'تفسير الجلالين', 'جلال الدين المحلي وجلال الدين السيوطي'),
  TafsirEdition('ar.qurtubi', 'تفسير القرطبي', 'أبو عبد الله القرطبي'),
  TafsirEdition('ar.miqbas', 'تنوير المقباس من تفسير ابن عباس', 'منسوب إلى ابن عباس'),
  TafsirEdition('ar.waseet', 'التفسير الوسيط', 'مجمع البحوث الإسلامية'),
  TafsirEdition('ar.baghawi', 'تفسير البغوي', 'الحسين بن مسعود البغوي'),
];

TafsirEdition tafsirEditionById(String id) => availableTafsirs.firstWhere(
      (edition) => edition.id == id,
      orElse: () => availableTafsirs.first,
    );
