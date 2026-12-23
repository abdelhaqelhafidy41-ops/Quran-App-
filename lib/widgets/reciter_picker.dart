import 'package:flutter/material.dart';

import '../data/reciters.dart';
import '../data/surahs.dart';
import '../l10n/l10n.dart';

/// بطاقة اختيار القارئ، تفتح قائمة بحث منظمة بدل القائمة المنسدلة الافتراضية.
class ReciterPicker extends StatelessWidget {
  const ReciterPicker({
    super.key,
    required this.selectedReciter,
    required this.favoriteReciterIds,
    required this.onToggleFavorite,
    required this.onSelected,
  });

  final Reciter selectedReciter;
  final Set<String> favoriteReciterIds;
  final ValueChanged<String> onToggleFavorite;
  final ValueChanged<Reciter> onSelected;

  void _openPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _ReciterPickerSheet(
        selectedId: selectedReciter.id,
        favoriteReciterIds: favoriteReciterIds,
        onToggleFavorite: onToggleFavorite,
        onSelected: (reciter) {
          Navigator.pop(sheetContext);
          onSelected(reciter);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openPicker(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: cs.primaryContainer,
                foregroundColor: cs.onPrimaryContainer,
                child: const Icon(Icons.record_voice_over_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('القارئ'),
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: cs.outline),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      selectedReciter.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(tr(selectedReciter.riwaya), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.primary, fontWeight: FontWeight.w600)),
                    Text(
                      tr('{n} من {total} سورة متاحة', {
                        'n': toArabicDigits(selectedReciter.surahCount),
                        'total': toArabicDigits(114),
                      }),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.outline),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.expand_more, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReciterPickerSheet extends StatefulWidget {
  const _ReciterPickerSheet({
    required this.selectedId,
    required this.favoriteReciterIds,
    required this.onToggleFavorite,
    required this.onSelected,
  });

  final String selectedId;
  final Set<String> favoriteReciterIds;
  final ValueChanged<String> onToggleFavorite;
  final ValueChanged<Reciter> onSelected;

  @override
  State<_ReciterPickerSheet> createState() => _ReciterPickerSheetState();
}

class _ReciterPickerSheetState extends State<_ReciterPickerSheet> {
  String _query = '';
  bool _favoritesOnly = false;
  String _countryFilter = '';
  String _riwayaFilter = '';

  void _openFilters() {
    final countries = reciters.map((r) => r.country).toSet().toList()..sort();
    final riwayat = reciters.map((r) => r.riwaya).toSet().toList()..sort();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (filterContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('تصفية القراء'),
                style: Theme.of(filterContext)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _countryFilter,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('الدولة')),
                items: [
                  DropdownMenuItem<String>(
                    value: '',
                    child: Text(tr('كل الدول')),
                  ),
                  ...countries.map(
                    (country) => DropdownMenuItem<String>(
                      value: country,
                      child: Text(tr(country)),
                    ),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _countryFilter = value ?? ''),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _riwayaFilter,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('الرواية')),
                items: [
                  DropdownMenuItem<String>(
                    value: '',
                    child: Text(tr('كل الروايات')),
                  ),
                  ...riwayat.map(
                    (riwaya) => DropdownMenuItem<String>(
                      value: riwaya,
                      child: Text(tr(riwaya)),
                    ),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _riwayaFilter = value ?? ''),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _countryFilter = '';
                        _riwayaFilter = '';
                      });
                      Navigator.pop(filterContext);
                    },
                    child: Text(tr('مسح التصفية')),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.pop(filterContext),
                    child: Text(tr('تطبيق')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final matches = reciters
        .where(
          (r) =>
              (!_favoritesOnly || widget.favoriteReciterIds.contains(r.id)) &&
              (_countryFilter.isEmpty || r.country == _countryFilter) &&
              (_riwayaFilter.isEmpty || r.riwaya == _riwayaFilter) &&
              r.name.toLowerCase().contains(_query.trim().toLowerCase()),
        )
        .toList();
    final filtered = <Reciter>[
      ...matches.where((r) => widget.favoriteReciterIds.contains(r.id)),
      ...matches.where((r) => !widget.favoriteReciterIds.contains(r.id)),
    ];

    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Material(
          color: cs.surface,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.menu_book_rounded, color: cs.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tr('اختيار القارئ'),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          toArabicDigits(filtered.length),
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: (value) =>
                                setState(() => _query = value),
                            decoration: InputDecoration(
                              hintText: tr('ابحث عن قارئ'),
                              prefixIcon: const Icon(Icons.search),
                              filled: true,
                              fillColor: cs.surfaceContainerLow,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: tr('تصفية القراء'),
                          onPressed: _openFilters,
                          icon: Icon(
                            Icons.tune_rounded,
                            color: _countryFilter.isNotEmpty ||
                                    _riwayaFilter.isNotEmpty
                                ? cs.primary
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FilterChip(
                        selected: _favoritesOnly,
                        avatar: Icon(
                          Icons.star_rounded,
                          color: _favoritesOnly ? cs.primary : cs.outline,
                        ),
                        label: Text(tr('المفضّلون فقط')),
                        onSelected: (value) =>
                            setState(() => _favoritesOnly = value),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: Text(tr('لا توجد نتائج')))
                    : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final reciter = filtered[index];
                          final selected = reciter.id == widget.selectedId;
                          return Material(
                            color: selected
                                ? cs.primaryContainer.withValues(alpha: 0.72)
                                : cs.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: selected
                                      ? cs.primary.withValues(alpha: 0.45)
                                      : Colors.transparent,
                                ),
                              ),
                              leading: CircleAvatar(
                                backgroundColor: selected
                                    ? cs.primary
                                    : cs.surfaceContainerHighest,
                                foregroundColor: selected
                                    ? cs.onPrimary
                                    : cs.onSurfaceVariant,
                                child: Icon(
                                  selected
                                      ? Icons.graphic_eq_rounded
                                      : Icons.person_outline_rounded,
                                ),
                              ),
                              title: Text(
                                reciter.name,
                                style: TextStyle(
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  color: selected
                                      ? cs.onPrimaryContainer
                                      : null,
                                ),
                              ),
                              subtitle: Text(
                                '${tr(reciter.riwaya)} • ${reciter.supportedSurahs == null
                                    ? tr('المصحف المرتّل • {n} سورة', {
                                        'n': toArabicDigits(reciter.surahCount),
                                      })
                                    : tr('تسجيلات متاحة لـ {n} سورة', {
                                        'n': toArabicDigits(reciter.surahCount),
                                      })}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: tr(
                                      widget.favoriteReciterIds.contains(
                                        reciter.id,
                                      )
                                          ? 'إزالة من المفضّلين'
                                          : 'إضافة إلى المفضّلين',
                                    ),
                                    onPressed: () {
                                      widget.onToggleFavorite(reciter.id);
                                      setState(() {});
                                    },
                                    icon: Icon(
                                      widget.favoriteReciterIds.contains(
                                        reciter.id,
                                      )
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      color:
                                          widget.favoriteReciterIds.contains(
                                            reciter.id,
                                          )
                                          ? cs.primary
                                          : cs.outline,
                                    ),
                                  ),
                                  selected
                                      ? Icon(
                                          Icons.check_circle,
                                          color: cs.primary,
                                        )
                                      : const Icon(Icons.chevron_left),
                                ],
                              ),
                              onTap: () => widget.onSelected(reciter),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
