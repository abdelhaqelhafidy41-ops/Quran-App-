import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/app_platform_service.dart';

class _LauncherIconOption {
  const _LauncherIconOption(this.id, this.color, this.ar, this.en, this.fr);
  final String id;
  final Color color;
  final String ar;
  final String en;
  final String fr;

  String get label => switch (L10n.lang) {
        'en' => en,
        'fr' => fr,
        _ => ar,
      };
}

const _options = [
  _LauncherIconOption('green', Color(0xFF0E5A43), 'زمردي', 'Emerald', 'Émeraude'),
  _LauncherIconOption('blue', Color(0xFF315A88), 'أزرق', 'Blue', 'Bleu'),
  _LauncherIconOption('violet', Color(0xFF69467E), 'أرجواني', 'Violet', 'Violet'),
  _LauncherIconOption('teal', Color(0xFF167C7A), 'فيروزي', 'Teal', 'Turquoise'),
];

/// مكوّن اختيار أيقونة التطبيق من إعدادات النظام.
class LauncherIconPicker extends StatefulWidget {
  const LauncherIconPicker({super.key});

  @override
  State<LauncherIconPicker> createState() => _LauncherIconPickerState();
}

class _LauncherIconPickerState extends State<LauncherIconPicker> {
  String _selected = 'green';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppPlatformService.currentLauncherIcon().then((id) {
      if (!mounted) return;
      setState(() {
        _selected = id;
        _loading = false;
      });
    });
  }

  Future<void> _choose() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        final cs = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _label('اختر لون الأيقونة', 'Choose an icon color', 'Choisissez une couleur'),
                  style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _options.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisExtent: 112,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemBuilder: (context, index) {
                    final option = _options[index];
                    final selected = option.id == _selected;
                    return Material(
                      color: selected ? cs.primaryContainer : cs.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => Navigator.of(context).pop(option.id),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(color: option.color, borderRadius: BorderRadius.circular(18)),
                                child: const Icon(Icons.menu_book_rounded, color: Color(0xFFFFF3D6), size: 30),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(option.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                              ),
                              if (selected) Icon(Icons.check_circle, color: cs.primary),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
    if (id == null) return;
    final ok = await AppPlatformService.setLauncherIcon(id);
    if (!mounted) return;
    if (ok) {
      setState(() => _selected = id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_label('تم تغيير أيقونة التطبيق', 'App icon changed', 'Icône de l’application modifiée'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_label('تعذّر تغيير الأيقونة على هذا الجهاز', 'Could not change the icon on this device', 'Impossible de changer l’icône sur cet appareil'))),
      );
    }
  }

  String _label(String ar, String en, String fr) => switch (L10n.lang) {
        'en' => en,
        'fr' => fr,
        _ => ar,
      };

  @override
  Widget build(BuildContext context) {
    final selected = _options.firstWhere(
      (option) => option.id == _selected,
      orElse: () => _options.first,
    );
    return ListTile(
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: selected.color, borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.menu_book_rounded, color: Color(0xFFFFF3D6)),
      ),
      title: Text(_label('أيقونة التطبيق', 'App icon', 'Icône de l’application')),
      subtitle: Text(_loading
          ? _label('جارٍ تحميل الاختيار…', 'Loading selection…', 'Chargement du choix…')
          : _label('اللون الحالي: ${selected.label}', 'Current color: ${selected.label}', 'Couleur actuelle : ${selected.label}')),
      trailing: const Icon(Icons.chevron_right),
      onTap: _loading ? null : _choose,
    );
  }
}
