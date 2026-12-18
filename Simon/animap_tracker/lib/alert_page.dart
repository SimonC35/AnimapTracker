import 'package:material_ui/material_ui.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/widgets.dart';

class AlertPage extends StatelessWidget {
  const AlertPage({super.key});

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: Icons.notifications, text: context.tr("_alertText"));
}
