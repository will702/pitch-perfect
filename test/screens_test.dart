import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_perfect/app/providers.dart';
import 'package:pitch_perfect/app/theme.dart';
import 'package:pitch_perfect/core/metrics/metrics_aggregator.dart';
import 'package:pitch_perfect/features/history/presentation/history_screen.dart';
import 'package:pitch_perfect/features/home/presentation/home_screen.dart';
import 'package:pitch_perfect/features/practice/application/practice_session_controller.dart';
import 'package:pitch_perfect/features/practice/domain/practice_session.dart';
import 'package:pitch_perfect/features/practice/domain/session_metrics.dart';
import 'package:pitch_perfect/features/practice/presentation/practice_screen.dart';
import 'package:pitch_perfect/features/practice/presentation/widgets/transcript_view.dart';
import 'package:pitch_perfect/features/session_result/presentation/session_result_screen.dart';
import 'package:pitch_perfect/features/session_setup/presentation/session_setup_screen.dart';
import 'package:pitch_perfect/features/settings/application/settings.dart';
import 'package:pitch_perfect/features/settings/presentation/settings_screen.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings();
}

class _Live extends PracticeSessionController {
  _Live({this.active = true});
  final bool active;

  @override
  Future<void> start(SessionConfig config) async {
    state = PracticeRunning(
      metrics: const LiveSessionMetrics(partialTranscript: 'First words', currentRms: .04),
      transcript: const [],
      feedback: null,
      keywordsHit: List.filled(config.keywords.length, false),
      config: config,
      micActive: active,
      simulated: true,
    );
  }
}

void main() {
  final config = SessionConfig(
    title: 'A very long rehearsal title for a narrow screen',
    keywords: List.filled(10, 'An unusually long key point'),
  );
  final session = PracticeSession(
    id: 'test',
    config: config,
    startedAt: DateTime(2026),
    endedAt: DateTime(2026, 1, 1, 0, 1),
    metrics: const SessionMetrics(),
    transcript: const [],
    feedback: const [],
    snapshots: const [],
    pauses: const [],
    engine: 'mock',
    complete: false,
  );
  for (final b in Brightness.values) {
    for (final size in const [Size(320, 568), Size(412, 915), Size(1024, 768)]) {
      testWidgets('six practice screens at $size in $b', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        for (final screen in [
          const HomeScreen(),
          const SettingsScreen(),
          const HistoryScreen(),
          const SessionSetupScreen(),
          PracticeScreen(config: config),
          SessionResultScreen(session: session),
        ]) {
          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                settingsProvider.overrideWith(_Settings.new),
                modelReadyProvider.overrideWith((_) async => true),
                sessionHistoryProvider.overrideWith((_) => Stream.value([session])),
                practiceSessionControllerProvider.overrideWith(_Live.new),
              ],
              child: MaterialApp(
                theme: buildTheme(b),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(size.width == 320 ? 1.6 : 1)),
                  child: child!,
                ),
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
          if (screen is PracticeScreen) {
            expect(find.text('Stop practice').hitTestable(), findsOneWidget);
            expect(find.text('Simulated transcript'), findsOneWidget);
            expect(
              tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value,
              closeTo(.2, .001),
            );
          }
          if (screen is SessionResultScreen) {
            expect(find.text('Incomplete session'), findsOneWidget);
            expect(find.text('Export latency benchmark (JSON)'), findsNothing);
          }
          if (screen is SessionSetupScreen) {
            await tester.ensureVisible(find.text('Script'));
            await tester.tap(find.text('Script'));
            await tester.pumpAndSettle();
            tester.view.viewInsets = const FakeViewPadding(bottom: 220);
            await tester.pumpAndSettle();
            expect(find.text('Start practice').hitTestable(), findsOneWidget);
            await tester.tap(find.text('Start practice'));
            await tester.pumpAndSettle();
            expect(find.text('Enter your script to continue'), findsOneWidget);
            tester.view.resetViewInsets();
            await tester.pumpAndSettle();
          }
        }
      });
    }
  }
  testWidgets('a stalled mic clears the meter and keeps Stop available', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [practiceSessionControllerProvider.overrideWith(() => _Live(active: false))],
        child: MaterialApp(home: PracticeScreen(config: config)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Microphone stalled'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0);
    expect(find.text('Stop practice').hitTestable(), findsOneWidget);
  });
  testWidgets('reviewing earlier words suspends auto-follow until return to live', (tester) async {
    Future<void> show(String suffix) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 180,
              child: TranscriptView(segments: const [], partial: '${"line\n" * 45}$suffix'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show('one');
    await show('two');
    await tester.drag(find.byType(ListView), const Offset(0, 240));
    await tester.pumpAndSettle();
    await show('three');
    await tester.tap(find.text('Return to live'));
    await tester.pumpAndSettle();
    expect(find.text('Return to live'), findsNothing);
  });
}
