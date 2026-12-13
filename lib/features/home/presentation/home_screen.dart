import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../history/presentation/history_screen.dart';
import '../../session_setup/presentation/session_setup_screen.dart';
import '../../settings/presentation/settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final t = theme.textTheme;
    final last = ref.watch(sessionHistoryProvider).value?.firstOrNull;
    final status = ref.watch(settingsProvider).useLocalAsr
        ? ref
              .watch(modelReadyProvider)
              .when(
                data: (ready) => ready ? 'Ready offline' : 'First practice downloads 104 MB',
                loading: () => 'Checking model…',
                error: (_, _) => 'Model unavailable',
              )
        : 'Simulation enabled';
    void go(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(
        title: const Text('PitchPerfect'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => go(const SettingsScreen()),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(Icons.graphic_eq_rounded, size: 44, color: cs.onPrimaryContainer),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Rehearse your talk',
                    style: t.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Follow your words live and get feedback on pace, pauses and delivery.',
                    style: t.bodyLarge?.copyWith(color: cs.onPrimaryContainer),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => go(const SessionSetupScreen()),
                    icon: const Icon(Icons.mic_rounded),
                    label: const Text('Start practice'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    status,
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(color: cs.onPrimaryContainer),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text('Practice history', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const Icon(Icons.history_rounded),
                title: Text(
                  last?.config.title ?? 'Your first rehearsal',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  last == null
                      ? 'Finished sessions will appear here.'
                      : '${last.sourceLabel} · ${last.metrics.averageWpm.round()} WPM${last.complete ? "" : " · Incomplete"}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => go(const HistoryScreen()),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Audio stays on your device and is never saved.',
              textAlign: TextAlign.center,
              style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
