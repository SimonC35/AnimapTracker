import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/theme.dart';
import 'package:animap_tracker/widgets.dart';

class AlertPage extends StatefulWidget {
  const AlertPage({super.key});

  @override
  State<AlertPage> createState() => _AlertPageState();
}

class _AlertPageState extends State<AlertPage> {
  int? _animalId; // null : tous les animaux

  Future<void> _deleteAll(Set<int> ids) async {
    final state = context.read<AppState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('_deleteAlerts')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('_cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('_delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.removeAlerts(ids);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final animals = {for (final a in state.animals) a.id: a};
    final filter = animals.containsKey(_animalId) ? _animalId : null;
    final alerts = [
      for (final a in state.alerts.reversed)
        if (filter == null || a.animalId == filter) a,
    ];
    final ids = {for (final a in alerts) a.id};

    Widget chip(String label, int? id) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: filter == id,
        onSelected: (_) => setState(() => _animalId = id),
      ),
    );

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: SectionTitle(context.tr('_alerts'))),
                IconButton(
                  tooltip: context.tr('_markRead'),
                  onPressed: alerts.any((a) => !a.read)
                      ? () => state.markRead(ids)
                      : null,
                  icon: const Icon(Icons.done_all),
                ),
                IconButton(
                  tooltip: context.tr('_deleteAll'),
                  onPressed: alerts.isEmpty ? null : () => _deleteAll(ids),
                  icon: const Icon(Icons.delete_sweep),
                ),
              ],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  chip(context.tr('_all'), null),
                  for (final a in animals.values)
                    chip('${speciesEmoji(a.species)} ${a.name}', a.id),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: alerts.isEmpty
                  ? EmptyState(
                      icon: Icons.notifications_none,
                      text: context.tr('_noAlert'),
                    )
                  : ListView.builder(
                      itemCount: alerts.length,
                      itemBuilder: (context, i) => AlertTile(
                        alerts[i],
                        key: ValueKey(alerts[i].id),
                        onDelete: () => state.removeAlerts({alerts[i].id}),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une alerte. Un appui ouvre la carte à l'endroit où elle s'est produite.
class AlertTile extends StatelessWidget {
  const AlertTile(this.alert, {super.key, this.onDelete});

  final Alert alert;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final animal = state.animals.where((a) => a.id == alert.animalId);
    final exit = alert.type == AlertType.exit;
    final weight = alert.read ? FontWeight.normal : FontWeight.bold;

    return AppCard(
      onTap: () {
        state.openAlert(alert.id);
        context.read<NavigationProvider>().changeTab(2);
      },
      child: Row(
        children: [
          Icon(
            exit ? Icons.warning : Icons.check_circle,
            color: exit ? Colors.red.shade700 : AppColors.green,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${animal.firstOrNull?.name ?? ''} '
                  '${context.tr(alertKey(alert.type))}',
                  style: TextStyle(fontWeight: weight),
                ),
                Text(
                  alert.read
                      ? formatDate(alert.position.date)
                      : '${formatDate(alert.position.date)} · '
                            '${context.tr('_unread')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: context.tr('_delete'),
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
    );
  }
}
