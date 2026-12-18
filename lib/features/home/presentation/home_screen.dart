import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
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
    final history = ref.watch(sessionHistoryProvider);
    final last = history.value?.firstOrNull;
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
      body: SafeArea(
        child: StudioBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            children: [
              Row(
                children: [
                  Image.asset('assets/brand/mark.png', width: 32, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('PitchPerfect', style: t.titleLarge),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: () => go(const SettingsScreen()),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark ? cs.surfaceContainerLow : ink,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CustomPaint(size: Size.fromHeight(68), painter: _TimingScale()),
                      const SizedBox(height: 24),
                      Text(
                        'Rehearse\nyour talk',
                        style: t.displaySmall!.copyWith(
                          fontSize: MediaQuery.sizeOf(context).width < 360 ? 32 : 44,
                          height: 1.06,
                          letterSpacing: -1.2,
                          fontWeight: FontWeight.w800,
                          color: paper,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Follow your words live and get feedback on pace, pauses and delivery.',
                        style: t.bodyLarge!.copyWith(color: const Color(0xFFCBDAD5)),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: mint, foregroundColor: ink),
                        onPressed: () => go(const SessionSetupScreen()),
                        icon: const Icon(Icons.mic_rounded),
                        label: const Text('Start rehearsal'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        status,
                        textAlign: TextAlign.center,
                        style: t.labelMedium!.copyWith(color: const Color(0xFFCBDAD5)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              ListTile(
                onTap: () => go(const HistoryScreen()),
                title: Text('Practice history', style: t.titleLarge),
                trailing: const Icon(Icons.arrow_forward_rounded),
              ),
              const Divider(height: 16),
              ListTile(
                onTap: () => go(const HistoryScreen()),
                leading: Icon(Icons.history_rounded, color: cs.primary),
                title: Text(
                  last?.config.title ??
                      (history.hasError
                          ? 'History unavailable'
                          : history.isLoading
                          ? 'Loading…'
                          : 'Your first rehearsal'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: last == null
                    ? history.hasError || history.isLoading
                          ? null
                          : const Text('Finished sessions will appear here.')
                    : Text(
                        '${last.sourceLabel} · ${last.metrics.averageWpm.round()} WPM${last.complete ? "" : " · Incomplete"}',
                      ),
                trailing: last?.metrics.overallScore == null
                    ? null
                    : Text(
                        '${last!.metrics.overallScore!.round()}',
                        style: t.titleLarge!.copyWith(color: cs.primary),
                      ),
              ),
              const Divider(),
              Row(
                children: [
                  Icon(Icons.lock_outline_rounded, size: 16, color: cs.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Audio stays on your device and is never saved.',
                      style: t.bodySmall!.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A printed timing ruler with a single playhead, independent of live input.
class _TimingScale extends CustomPainter {
  const _TimingScale();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final count = math.max(1, (size.width / 6).floor());
    final cue = (count * .68).round();
    for (var i = 0; i <= count; i++) {
      final x = i * size.width / count;
      final half = i == cue
          ? 31.0
          : (i % 5 == 0 ? 18.0 : 7.0) + 7 * math.sin(i * math.pi / 10).abs();
      paint.color = i <= cue ? mint : const Color(0xFF58706A);
      canvas.drawLine(Offset(x, 34 - half), Offset(x, 34 + half), paint);
      if (i == cue) canvas.drawCircle(Offset(x, 4), 4, paint);
    }
  }

  @override
  bool shouldRepaint(_TimingScale oldDelegate) => false;
}
