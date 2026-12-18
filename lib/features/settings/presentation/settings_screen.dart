import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: StudioBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text('Speech recognition', style: Theme.of(context).textTheme.titleLarge),
            SwitchListTile(
              title: const Text('On-device Whisper recognition'),
              subtitle: Text(
                !s.useLocalAsr
                    ? 'Simulated text only. Excluded from benchmarks.'
                    : ref
                          .watch(modelReadyProvider)
                          .when(
                            data: (ready) => ready
                                ? 'Whisper Tiny · Ready offline'
                                : 'First use downloads 104 MB over the internet.',
                            loading: () => 'Checking model…',
                            error: (_, _) => 'Cannot access the model folder.',
                          ),
              ),
              value: s.useLocalAsr,
              onChanged: (v) => n.update(s.copyWith(useLocalAsr: v)),
            ),
            const Divider(),
            const SizedBox(height: 8),
            Text('Pace reminders', style: Theme.of(context).textTheme.titleLarge),
            ListTile(title: Text('"Too slow" below ${s.slowWpm.round()} WPM')),
            Slider(
              semanticFormatterCallback: (v) => '${v.round()} words per minute',
              value: s.slowWpm,
              min: 60,
              max: 130,
              onChanged: (v) => n.update(s.copyWith(slowWpm: v), persist: false),
              onChangeEnd: (v) => n.update(s.copyWith(slowWpm: v)),
            ),
            ListTile(title: Text('"Too fast" above ${s.fastWpm.round()} WPM')),
            Slider(
              semanticFormatterCallback: (v) => '${v.round()} words per minute',
              value: s.fastWpm,
              min: 150,
              max: 240,
              onChanged: (v) => n.update(s.copyWith(fastWpm: v), persist: false),
              onChangeEnd: (v) => n.update(s.copyWith(fastWpm: v)),
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.lock_outline, color: Theme.of(context).colorScheme.primary),
              title: const Text('Privacy'),
              subtitle: const Text(
                'The microphone is only active during a session (shown on screen). Audio is analysed on this device and never saved; session details, scripts, transcripts and derived metrics are stored locally.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
