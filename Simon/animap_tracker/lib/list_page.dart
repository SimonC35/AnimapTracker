import 'package:material_ui/material_ui.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/widgets.dart';

class ListPage extends StatelessWidget {
  const ListPage({super.key});

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: Icons.dehaze, text: context.tr("_listText"));
}
