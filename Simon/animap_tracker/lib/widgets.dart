import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/theme.dart';

/// Titre d'une partie de page.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        color: AppColors.green,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

/// Carte blanche arrondie, éventuellement cliquable.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

/// Message affiché quand une page n'a rien à montrer.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: AppColors.greenLight),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

/// État d'un animal : dans sa zone, sorti, ou sans zone.
class ZoneStatus extends StatelessWidget {
  const ZoneStatus(this.animalId, {super.key});

  final int animalId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final (icon, color, key) = switch (state.isInZone(animalId)) {
      true => (Icons.check_circle, AppColors.green, '_inZone'),
      false => (Icons.warning, Colors.red.shade700, '_outOfZone'),
      null when state.positionsOf(animalId).isEmpty => (
        Icons.gps_off,
        Colors.grey.shade700,
        '_noPosition',
      ),
      null => (Icons.circle_outlined, Colors.grey.shade700, '_noZone'),
    };
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(context.tr(key), style: TextStyle(color: color)),
        ),
      ],
    );
  }
}

/// Animal sur une carte.
class AnimalMarker extends StatelessWidget {
  const AnimalMarker(this.animal, {super.key});

  final Animal animal;

  @override
  Widget build(BuildContext context) => Semantics(
    label: animal.name,
    button: true,
    child: Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: animalColor(animal.id), width: 3),
      ),
      child: ExcludeSemantics(
        child: Text(
          speciesEmoji(animal.species),
          style: const TextStyle(fontSize: 20),
          textScaler: TextScaler.noScaling,
        ),
      ),
    ),
  );
}
