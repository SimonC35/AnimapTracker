import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/theme.dart';
import 'package:animap_tracker/widgets.dart';
import 'package:animap_tracker/zone_page.dart';

class ListPage extends StatefulWidget {
  const ListPage({super.key});

  @override
  State<ListPage> createState() => _ListPageState();
}

class _ListPageState extends State<ListPage> {
  String _search = '';

  Future<void> _add() async {
    final result = await showDialog<_AnimalForm>(
      context: context,
      builder: (_) => const _AnimalDialog(),
    );
    if (result == null || !mounted) return;
    await context.read<AppState>().addAnimal(result.name, result.species);
  }

  @override
  Widget build(BuildContext context) {
    final animals = context.watch<AppState>().animals;
    final search = _search.trim().toLowerCase();
    final found = [
      for (final a in animals)
        if (a.name.toLowerCase().contains(search)) a,
    ];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'addAnimal',
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(context.tr('_add')),
      ),
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(context.tr('_myAnimals')),
              TextField(
                onChanged: (value) => setState(() => _search = value),
                decoration: InputDecoration(
                  labelText: context.tr('_search'),
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: found.isEmpty
                    ? SingleChildScrollView(
                        child: EmptyState(
                          icon: Icons.pets,
                          text: context.tr(
                            animals.isEmpty ? '_noAnimal' : '_noResult',
                          ),
                        ),
                      )
                    : ListView(
                        // Laisse la place au bouton d'ajout
                        padding: const EdgeInsets.only(bottom: 88),
                        children: [
                          for (final a in found)
                            _AnimalTile(a, key: ValueKey(a.id)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimalTile extends StatelessWidget {
  const _AnimalTile(this.animal, {super.key});

  final Animal animal;

  Future<void> _rename(BuildContext context) async {
    final state = context.read<AppState>();
    final result = await showDialog<_AnimalForm>(
      context: context,
      builder: (_) => _AnimalDialog(animal: animal),
    );
    if (result != null) await state.renameAnimal(animal.id, result.name);
  }

  Future<void> _delete(BuildContext context) async {
    final state = context.read<AppState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${context.tr('_delete')} ${animal.name}'),
        content: Text(context.tr('_deleteText')),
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
    if (confirmed == true) await state.removeAnimal(animal.id);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final last = state.positionsOf(animal.id).lastOrNull;
    // Le menu se construit au moment du clic, trop tard pour traduire
    final zone = context.tr('_zone');
    final rename = context.tr('_rename');
    final delete = context.tr('_delete');

    return AppCard(
      onTap: () {
        state.selectAnimal(animal.id);
        context.read<NavigationProvider>().changeTab(2);
      },
      child: Row(
        children: [
          ExcludeSemantics(
            child: Text(
              speciesEmoji(animal.species),
              style: const TextStyle(fontSize: 32),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  animal.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(context.tr(speciesKey(animal.species))),
                const SizedBox(height: 4),
                ZoneStatus(animal.id),
                if (last != null)
                  Text(
                    '${context.tr('_lastPosition')} ${formatDate(last.date)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          PopupMenuButton<void Function(BuildContext)>(
            onSelected: (action) => action(context),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: (context) => ZonePage.open(context, animal),
                child: Text(zone),
              ),
              PopupMenuItem(value: _rename, child: Text(rename)),
              PopupMenuItem(value: _delete, child: Text(delete)),
            ],
          ),
        ],
      ),
    );
  }
}

typedef _AnimalForm = ({String name, Species species});

/// Ajout d'un animal, ou renommage si [animal] est donné.
class _AnimalDialog extends StatefulWidget {
  const _AnimalDialog({this.animal});

  final Animal? animal;

  @override
  State<_AnimalDialog> createState() => _AnimalDialogState();
}

class _AnimalDialogState extends State<_AnimalDialog> {
  late final _name = TextEditingController(text: widget.animal?.name);
  late Species _species = widget.animal?.species ?? Species.dog;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();

    return AlertDialog(
      scrollable: true, // utilisable avec le clavier ouvert
      title: Text(context.tr(widget.animal == null ? '_add' : '_rename')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 20,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.tr('_animalName'),
              border: const OutlineInputBorder(),
            ),
          ),
          if (widget.animal == null)
            Wrap(
              spacing: 8,
              children: [
                for (final s in Species.values)
                  ChoiceChip(
                    label: Text(
                      '${speciesEmoji(s)} ${context.tr(speciesKey(s))}',
                    ),
                    selected: s == _species,
                    onSelected: (_) => setState(() => _species = s),
                  ),
              ],
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('_cancel')),
        ),
        FilledButton(
          onPressed: name.isEmpty
              ? null
              : () => Navigator.pop(context, (name: name, species: _species)),
          child: Text(context.tr('_save')),
        ),
      ],
    );
  }
}
