import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/router.dart';
import '../../core/theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dwarf_avatar.dart';
import '../../data/models.dart';

enum _Filter {
  all('Wszystkie'),
  available('Dostępne'),
  placed('W budynkach');

  const _Filter(this.label);
  final String label;

  bool accepts(DwarfView view) => switch (this) {
    _Filter.all => true,
    _Filter.available => view.isAvailable,
    _Filter.placed => view.isPlaced,
  };
}

/// Inventory (FR5.1-FR5.4).
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  var _filter = _Filter.all;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: GameBuilder(
      builder: (context, game) {
        final items = game.inventory.where(_filter.accepts).toList();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const Text('Inwentarz', style: AppText.screenTitle),
              const SizedBox(height: 16),
              Row(
                children: [
                  _SummaryCard(label: 'Dostępne', value: game.availableCount, color: AppColors.goldText),
                  const SizedBox(width: 8),
                  _SummaryCard(label: 'W budynkach', value: game.placedCount, color: AppColors.myMajor),
                  const SizedBox(width: 8),
                  _SummaryCard(label: 'Zebrane', value: game.inventory.length, color: AppColors.ink),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: [
                  for (final filter in _Filter.values)
                    _FilterPill(
                      label: filter.label,
                      selected: filter == _filter,
                      onTap: () => setState(() => _filter = filter),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Text(
                          'Nie masz tu jeszcze krasnali.\nSzukaj ich na mapie.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.muted),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: 128,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) => _DwarfTile(view: items[index]),
                      ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.label),
          Text(
            '$value',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    ),
  );
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.ink : AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.ink),
        ),
      ),
    ),
  );
}

class _DwarfTile extends StatelessWidget {
  const _DwarfTile({required this.view});

  final DwarfView view;

  @override
  Widget build(BuildContext context) {
    final placedIn = view.placedIn;
    return GestureDetector(
      onTap: () =>
          placedIn != null ? context.go(buildingLocation(placedIn)) : context.push(dwarfLocation(view.dwarf.id)),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
        child: Column(
          children: [
            Container(
              height: 62,
              decoration: BoxDecoration(
                color: placedIn == null ? AppColors.goldSoft : AppColors.myMajorTile,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  Center(child: DwarfAvatar(size: 48, faded: placedIn != null)),
                  if (placedIn != null)
                    Positioned(
                      right: 5,
                      bottom: 5,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(color: AppColors.myMajor, shape: BoxShape.circle),
                        child: const Icon(Icons.apartment, size: 12, color: Colors.white),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Text(
              view.dwarf.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Text(
              placedIn == null ? 'dostępny' : 'w $placedIn',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: placedIn == null ? AppColors.success : AppColors.myMajor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
