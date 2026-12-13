import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../session_result/presentation/session_result_screen.dart';
import '../application/practice_session_controller.dart';
import '../domain/practice_session.dart';
import 'widgets/transcript_view.dart';

String fmtDuration(Duration d) {
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key, required this.config});
  final SessionConfig config;

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(practiceSessionControllerProvider.notifier).start(widget.config);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = ref.read(practiceSessionControllerProvider.notifier);
    final state = ref.watch(practiceSessionControllerProvider);

    ref.listen(practiceSessionControllerProvider, (_, next) {
      if (next is PracticeCompleted) {
        final session = next.session;
        final json = session.engine == 'whisper-tiny-int8' && session.complete
            ? ctrl.latency?.toJson(
                modelRevision: session.modelRevision,
                engine: session.engine,
                language: session.config.language,
                complete: session.complete,
              )
            : null;
        ctrl.reset();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => SessionResultScreen(session: next.session, benchmarkJson: json),
          ),
        );
      }
    });
    // Benchmark hook: stamp rendered_at after the frame that showed new results.
    final recorder = ctrl.latency;
    final sample = recorder?.samples.lastOrNull;
    if (state is PracticeRunning && sample != null && sample.renderedAt == null) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) recorder!.markRendered(sample);
      });
    }
    ref.listen(practiceSessionControllerProvider, (before, after) {
      if (before is PracticeInitializing && after is! PracticeInitializing) {
        ref.invalidate(modelReadyProvider);
      }
    });

    final running = state is PracticeRunning;
    return PopScope(
      canPop: !running && state is! PracticeStopping && state is! PracticeInitializing,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && state is PracticeInitializing) {
          if (_cancelling) return;
          _cancelling = true;
          await ctrl.cancelStart();
          if (context.mounted) Navigator.pop(context);
          return;
        }
        if (!didPop && state is PracticeStopping) return;
        if (!didPop) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Tap Stop practice to end the session.')));
        } else {
          ctrl.reset();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              Icon(
                Icons.mic,
                color: running && state.micActive
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).disabledColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(widget.config.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          actions: [
            if (state is PracticeRunning)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    fmtDuration(state.metrics.duration),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: StudioBody(child: _body(context, state, ctrl)),
      ),
    );
  }

  Widget _body(BuildContext context, PracticeState state, PracticeSessionController ctrl) {
    switch (state) {
      case PracticeIdle():
        return const Center(child: CircularProgressIndicator());
      case PracticeInitializing(:final progress):
        return Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(progress == null ? 'Preparing…' : 'Downloading speech model…'),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(value: progress),
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: const Text('Cancel'),
                  ),
                  if (progress != null) Text('${(progress * 100).round()}%'),
                ],
              ),
            ),
          ),
        );
      case PracticeStopping():
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Finishing…')],
          ),
        );
      case PracticeError(:final error):
        return Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
                  const SizedBox(height: 12),
                  Text('$error', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ctrl.start(widget.config),
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: () {
                      ctrl.reset();
                      Navigator.of(context).pop();
                    },
                    child: const Text('Back'),
                  ),
                ],
              ),
            ),
          ),
        );
      case PracticeCompleted():
        return const SizedBox.shrink();
      case PracticeRunning():
        return _running(context, state, ctrl);
    }
  }

  Widget _running(BuildContext context, PracticeRunning s, PracticeSessionController ctrl) {
    final m = s.metrics;
    final t = Theme.of(context).textTheme;
    final std = m.rollingPitchStdDev;
    final pitch = std == null
        ? '—'
        : std < 15
        ? 'Flat'
        : std < 30
        ? 'Moderate'
        : 'Varied';
    final base = m.rmsBaseline;
    final volume = base == null
        ? 'Calibrating…'
        : m.currentRms < base * 0.65
        ? 'Low'
        : m.currentRms > base * 1.8
        ? 'Spiking'
        : 'Stable';
    final target = s.config.targetDurationSeconds;

    final colors = Theme.of(context).colorScheme;
    final latency = ctrl.latency?.lastPartialMs;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (target != null)
            LinearProgressIndicator(value: (m.duration.inSeconds / target).clamp(0.0, 1.0)),
          Expanded(
            child: LayoutBuilder(
              builder: (context, bounds) => ListView(
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        !s.micActive
                            ? 'Microphone stalled'
                            : s.simulated
                            ? 'Simulated transcript'
                            : 'Listening',
                        style: t.titleMedium?.copyWith(
                          color: s.micActive ? colors.primary : colors.error,
                        ),
                      ),
                      if (!s.simulated && latency != null)
                        Text('Partial delay · $latency ms', style: t.labelMedium),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    semanticsLabel: 'Microphone level',
                    // Expand quiet input while keeping the full normalized RMS range.
                    value: s.micActive ? math.sqrt(m.currentRms.clamp(0.0, 1.0)) : 0,
                    stopIndicatorRadius: 0,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: (bounds.maxHeight - 286).clamp(176.0, 600.0),
                    child: Card(
                      color: colors.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: TranscriptView(segments: s.transcript, partial: m.partialTranscript),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (s.feedback != null)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Text(
                          s.feedback!.message,
                          style: t.titleMedium?.copyWith(
                            color: s.feedback!.severity == FeedbackSeverity.warning
                                ? colors.tertiary
                                : colors.primary,
                          ),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(label: 'WPM', value: m.rollingWpm.round().toString()),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MetricCard(label: 'Fillers', value: '${m.fillerCount}'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MetricCard(label: 'Pauses', value: '${m.pauseCount}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Pitch variation: $pitch   ·   Volume: $volume', style: t.bodyMedium),
                  if (s.keywordsHit.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Key points', style: t.titleSmall),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (var i = 0; i < s.keywordsHit.length; i++)
                          Chip(
                            avatar: Icon(
                              s.keywordsHit[i] ? Icons.check_circle : Icons.circle_outlined,
                              size: 18,
                            ),
                            label: Text(s.config.keywords[i], overflow: TextOverflow.ellipsis),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: ctrl.stop,
            icon: const Icon(Icons.stop_rounded),
            label: const Text('Stop practice'),
          ),
        ],
      ),
    );
  }
}
