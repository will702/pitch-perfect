// Flutter-rendered README examples. All session data is fictional.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_perfect/app/providers.dart';
import 'package:pitch_perfect/app/theme.dart';
import 'package:pitch_perfect/core/metrics/metrics_aggregator.dart';
import 'package:pitch_perfect/features/home/presentation/home_screen.dart';
import 'package:pitch_perfect/features/practice/application/practice_session_controller.dart';
import 'package:pitch_perfect/features/practice/domain/practice_session.dart';
import 'package:pitch_perfect/features/practice/domain/session_metrics.dart';
import 'package:pitch_perfect/features/practice/domain/transcript_segment.dart';
import 'package:pitch_perfect/features/practice/presentation/practice_screen.dart';
import 'package:pitch_perfect/features/session_result/presentation/session_result_screen.dart';
import 'package:pitch_perfect/features/settings/application/settings.dart';

const _config = SessionConfig(title: 'Campus gardens');
const _words = [
  TranscriptSegment(
    id: '1',
    sessionId: 'demo',
    startSeconds: 0,
    endSeconds: 6,
    isFinal: true,
    text: 'What if the next meal you ate on campus grew just outside your classroom?',
  ),
  TranscriptSegment(
    id: '2',
    sessionId: 'demo',
    startSeconds: 7,
    endSeconds: 15,
    isFinal: true,
    text:
        'Last spring, we turned a strip of unused land behind the library into a vegetable garden.',
  ),
  TranscriptSegment(
    id: '3',
    sessionId: 'demo',
    startSeconds: 16,
    endSeconds: 21,
    isFinal: true,
    text: 'We started with six students, a bag of seeds and two borrowed shovels.',
  ),
];
final _session = PracticeSession(
  id: 'demo',
  config: _config,
  engine: 'mock',
  startedAt: DateTime(2026, 3, 12, 10),
  endedAt: DateTime(2026, 3, 12, 10, 1, 24),
  metrics: const SessionMetrics(
    averageWpm: 152,
    overallScore: 84,
    fillerCount: 4,
    averagePitchHz: 175,
    pitchStdDev: 23,
    volumeVariation: .32,
  ),
  transcript: _words,
  feedback: const [],
  pauses: const [],
  snapshots: const [
    MetricSnapshot(0, 110, null, .04),
    MetricSnapshot(14, 148, null, .06),
    MetricSnapshot(28, 136, null, .05),
    MetricSnapshot(42, 164, null, .04),
    MetricSnapshot(56, 171, null, .06),
    MetricSnapshot(70, 148, null, .05),
    MetricSnapshot(84, 152, null, .04),
  ],
);

class _DemoSettings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings(useLocalAsr: false);
}

class _Demo extends PracticeSessionController {
  @override
  Future<void> start(SessionConfig config) async {
    state = PracticeRunning(
      metrics: const LiveSessionMetrics(
        duration: Duration(seconds: 26),
        rollingWpm: 148,
        partialTranscript: 'By June, our first harvest was ready',
        currentRms: .124,
        rmsBaseline: .09,
        rollingPitchStdDev: 21,
        fillerCount: 1,
        pauseCount: 3,
      ),
      transcript: _words,
      feedback: const FeedbackEvent(
        type: 'pause',
        message: 'Pause before your next point.',
        timestamp: 25,
      ),
      keywordsHit: const [],
      config: config,
      micActive: true,
      simulated: true,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Manrope')..addFont(rootBundle.load('assets/fonts/Manrope.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final b in Brightness.values) {
    testWidgets('Render ${b.name} examples', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      for (final (name, page) in [
        ('home', const HomeScreen()),
        ('practice', const PracticeScreen(config: _config)),
        ('review', SessionResultScreen(session: _session)),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              settingsProvider.overrideWith(_DemoSettings.new),
              sessionHistoryProvider.overrideWith((_) => Stream.value([_session])),
              practiceSessionControllerProvider.overrideWith(_Demo.new),
            ],
            child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(b), home: page),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../docs/screens/$name-${b.name}.png'),
        );
      }
    });
  }
}
