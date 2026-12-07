import 'package:flutter/material.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../auth/account_section.dart';
import 'legal_page.dart';
import 'legal_texts.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: ListenableBuilder(
        listenable: Listenable.merge([appSettings, appGoals]),
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _Label(context.tr('au_account')),
              const AccountSection(),
              const SizedBox(height: 28),
              _Label(context.tr('theme')),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text(context.tr('theme_system')),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text(context.tr('theme_light')),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text(context.tr('theme_dark')),
                  ),
                ],
                selected: {appSettings.themeMode},
                onSelectionChanged: (s) => appSettings.setThemeMode(s.first),
              ),
              const SizedBox(height: 28),
              _Label(context.tr('app_language')),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'bn', label: Text('বাংলা')),
                ],
                selected: {appSettings.lang},
                onSelectionChanged: (s) => appSettings.setLang(s.first),
              ),
              const SizedBox(height: 28),
              _Label(context.tr('reading_mode')),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 'light',
                    label: Text(context.tr('mode_light')),
                  ),
                  ButtonSegment(
                    value: 'dark',
                    label: Text(context.tr('mode_dark')),
                  ),
                  ButtonSegment(
                    value: 'sepia',
                    label: Text(context.tr('mode_sepia')),
                  ),
                ],
                selected: {appSettings.readerMode},
                onSelectionChanged: (s) => appSettings.setReaderMode(s.first),
              ),
              const SizedBox(height: 28),
              _Label('${context.tr('daily_goal')} (${context.tr('goal_pages')})'),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (final g in const [5, 10, 15, 20, 30])
                    ButtonSegment(value: g, label: Text(context.digits(g))),
                ],
                selected: {
                  const [5, 10, 15, 20, 30].contains(appGoals.dailyGoal)
                      ? appGoals.dailyGoal
                      : 10,
                },
                onSelectionChanged: (s) => appGoals.setDailyGoal(s.first),
              ),
              const SizedBox(height: 28),
              _Label(context.tr('legal')),
              _LinkTile(
                label: context.tr('privacy_policy'),
                kind: 'privacy',
              ),
              _LinkTile(label: context.tr('terms'), kind: 'terms'),
              _LinkTile(label: context.tr('about_app'), kind: 'about'),
              const SizedBox(height: 28),
              Center(
                child: Text(
                  'Readora  •  ${context.tr('version')} ${context.digits(kAppVersion)}',
                  style: TextStyle(color: context.muted, fontSize: 12),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  const _LinkTile({required this.label, required this.kind});
  final String label;
  final String kind;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LegalPage(kind: kind)),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
