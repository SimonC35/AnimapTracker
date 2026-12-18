import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/config.dart';
import 'package:animap_tracker/first_page.dart';
import 'package:animap_tracker/form_dialog.dart';
import 'package:animap_tracker/localization.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/repository.dart';
import 'package:animap_tracker/theme.dart';
import 'package:animap_tracker/widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  /// Ouvre un formulaire et confirme l'enregistrement.
  Future<void> _openForm(
    BuildContext context,
    String saved,
    FormDialog dialog,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final done = await showDialog<bool>(
      context: context,
      builder: (_) => dialog,
    );
    if (done == true) messenger.showSnackBar(SnackBar(content: Text(saved)));
  }

  Future<void> _reset(BuildContext context, AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('_reset')),
        content: Text(context.tr('_resetText')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('_cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('_reset')),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.resetData();
  }

  void _logout(BuildContext context, AppState state) {
    final navigation = context.read<NavigationProvider>();
    state.logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute<void>(builder: (context) => const FirstPage()),
      (route) => false,
    );
    navigation.changeTab(0);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final account = state.account;
    final canEdit = state.canEditAccount;

    // Traduits ici, car les actions se déclenchent hors de l'affichage
    final nameLabel = context.tr('_name');
    final mailLabel = context.tr('_mail');
    final editTitle = context.tr('_editAccount');
    final passwordTitle = context.tr('_changePassword');
    final oldLabel = context.tr('_oldPassword');
    final newLabel = context.tr('_newPassword');
    final confirmLabel = context.tr('_confirmPassword');
    final saved = context.tr('_saved');

    FormFieldSpec password(String label) =>
        (label: label, initial: '', password: true, keyboard: null);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          SectionTitle(context.tr('_accountTitle')),
          _Group([
            ListTile(
              leading: const Icon(Icons.person, color: AppColors.greenIcon),
              title: Text(account?.name ?? ''),
              subtitle: Text(account?.email ?? ''),
              trailing: canEdit ? const Icon(Icons.edit) : null,
              onTap: !canEdit || account == null
                  ? null
                  : () => _openForm(
                      context,
                      saved,
                      FormDialog(
                        title: editTitle,
                        fields: [
                          (
                            label: nameLabel,
                            initial: account.name,
                            password: false,
                            keyboard: TextInputType.name,
                          ),
                          (
                            label: mailLabel,
                            initial: account.email,
                            password: false,
                            keyboard: TextInputType.emailAddress,
                          ),
                        ],
                        onSubmit: (v) => state.updateAccount(v[0], v[1]),
                      ),
                    ),
            ),
            if (canEdit)
              ListTile(
                leading: const Icon(Icons.lock, color: AppColors.greenIcon),
                title: Text(passwordTitle),
                trailing: const Icon(Icons.edit),
                onTap: () => _openForm(
                  context,
                  saved,
                  FormDialog(
                    title: passwordTitle,
                    fields: [
                      password(oldLabel),
                      password(newLabel),
                      password(confirmLabel),
                    ],
                    onSubmit: (v) async {
                      if (v[1] != v[2]) {
                        throw const DataException('_errorConfirm');
                      }
                      await state.changePassword(v[0], v[1]);
                    },
                  ),
                ),
              )
            else
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(context.tr('_accountReadOnly')),
              ),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.greenIcon),
              title: Text(context.tr('_logout')),
              onTap: () => _logout(context, state),
            ),
          ]),
          SectionTitle(context.tr('_preferences')),
          _Group([
            ListTile(
              leading: const Icon(Icons.language, color: AppColors.greenIcon),
              title: Text(context.tr('_language')),
              // Sous le titre : à côté, la place manque en grand texte
              subtitle: DropdownButton<String>(
                isExpanded: true,
                value: state.lang,
                underline: const SizedBox(),
                items: [
                  for (final MapEntry(key: code, value: name)
                      in AppLocalization.names.entries)
                    DropdownMenuItem(value: code, child: Text(name)),
                ],
                onChanged: (lang) => state.changeLang(lang!),
              ),
            ),
            SwitchListTile(
              secondary: const Icon(
                Icons.notifications,
                color: AppColors.greenIcon,
              ),
              title: Text(context.tr('_notifications')),
              subtitle: Text(context.tr('_notificationsText')),
              value: state.notificationsEnabled,
              onChanged: state.setNotificationsEnabled,
            ),
          ]),
          if (demoMode) ...[
            SectionTitle(context.tr('_demo')),
            _Group([
              ListTile(
                leading: const Icon(
                  Icons.restart_alt,
                  color: AppColors.greenIcon,
                ),
                title: Text(context.tr('_reset')),
                onTap: () => _reset(context, state),
              ),
            ]),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// Réglages regroupés dans une carte arrondie.
class _Group extends StatelessWidget {
  const _Group(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: Column(children: children),
  );
}
