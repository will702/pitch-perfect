# PitchPerfect — Architecture Specification

[COMP6822001 guidelines](comp6822001_final_project_guidelines.md) govern assessment. Use the [report checklist](docs/REPORT.md) to distinguish implementation from evidence. Keep live intermediate text, local inference, privacy and benchmark instrumentation intact. Document material AI assistance and student verification separately. Never substitute simulated runs for experiments or real participants. The app re-decodes bounded utterances on device. On stop, drain recognition and analysis before saving. Mark timed-out sessions incomplete. Keep engine, model revision and completion metadata in Sessions.extraJson.

## 1. Architecture Goals

The system should be:

- Real-time.
- Local-first.
- Modular.
- Testable.
- Model-agnostic.
- Suitable for Flutter.
- Easy to benchmark.

The core architecture separates:

1. Audio capture.
2. Speech recognition.
3. DSP/audio analysis.
4. Metrics aggregation.
5. Feedback logic.
6. UI.

---

## 2. High-Level Architecture

![On-device audio pipeline from microphone through Whisper and voice analysis to live coaching and saved results](docs/diagrams/pitchperfect.png)

The [session controller](lib/features/practice/application/practice_session_controller.dart) owns both workers. It broadcasts audio after model initialization, updates the live view as results arrive, and waits for both streams on Stop. The [shared contributor guide](AGENTS.md#session-contract) lists timing, shutdown and storage invariants.

### Regenerate the diagram

Edit [pitchperfect.mmd](docs/diagrams/pitchperfect.mmd). From the repository root, use Mermaid CLI with an available Chromium browser.

```sh
mmdc -i docs/diagrams/pitchperfect.mmd -o docs/diagrams/pitchperfect.png -b '#F7FBFA' -s 2
```

Inspect labels and arrow directions, then commit the source and PNG together. The [README](README.md#data-flow) uses a separate [illustration](docs/diagrams/rehearsal-workflow.jpg). If the workflow changes, update the [Nano Banana prompt](docs/diagrams/NANO_BANANA.md) and check the illustration against the revised Mermaid diagram.

---

## 3. Flutter Layers

```text
Presentation
    ↓
Application
    ↓
Domain
    ↓
Infrastructure
```

### Presentation

Responsible for:

- Widgets.
- Screens.
- Charts.
- Displaying live state.

### Application

Responsible for:

- Session lifecycle.
- Starting/stopping recording.
- Coordinating ASR + DSP.
- Managing timers.
- Aggregating streams.

### Domain

Contains:

- Entities.
- Interfaces.
- Metrics logic.
- Feedback rules.

### Infrastructure

Contains:

- Microphone implementation.
- sherpa-onnx bindings for Whisper Tiny INT8.
- SQLite/Drift.
- Pure Dart voice analysis in a separate isolate.

---

## 4. Suggested Directory Layout

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── router.dart
│   └── theme.dart
│
├── core/
│   ├── audio/
│   │   ├── audio_chunk.dart
│   │   ├── audio_capture_service.dart
│   │   └── record_audio_capture_service.dart
│   │
│   ├── speech/
│   │   ├── speech_recognition_engine.dart
│   │   ├── speech_recognition_result.dart
│   │   └── local_asr_engine.dart
│   │
│   ├── analysis/
│   │   ├── audio_analysis_engine.dart
│   │   ├── pitch_detector.dart
│   │   ├── rms_calculator.dart
│   │   ├── pause_detector.dart
│   │   └── filler_detector.dart
│   │
│   ├── feedback/
│   │   ├── feedback_engine.dart
│   │   └── feedback_rule.dart
│   │
│   ├── database/
│   │   ├── database.dart
│   │   └── tables/
│   │
│   └── utils/
│
├── features/
│   ├── home/
│   ├── session_setup/
│   ├── practice/
│   │   ├── application/
│   │   │   └── practice_session_controller.dart
│   │   ├── domain/
│   │   │   ├── practice_session.dart
│   │   │   ├── session_metrics.dart
│   │   │   └── transcript_segment.dart
│   │   └── presentation/
│   │       ├── practice_screen.dart
│   │       └── widgets/
│   │
│   ├── session_result/
│   ├── history/
│   └── settings/
│
└── shared/
    ├── widgets/
    └── extensions/
```

---

## 5. Audio Stream Contract

```dart
class AudioChunk {
  final Float32List samples;
  final int sampleRate;
  final int channelCount;
  final Duration timestamp;

  const AudioChunk({
    required this.samples,
    required this.sampleRate,
    required this.channelCount,
    required this.timestamp,
  });
}
```

Internal normalization target:

```text
16,000 Hz
mono
Float32 [-1, 1]
```

---

## 6. ASR Contract

[SpeechRecognitionEngine](lib/core/speech/speech_recognition_engine.dart) exposes initialization progress, initialization, recognition, reset and disposal. Its `recognize` method takes the broadcast stream of audio chunks and emits [SpeechRecognitionResult](lib/core/speech/speech_recognition_result.dart) events with audio offsets and optional timing information. The UI replaces the current partial in place. Only final segments enter the saved transcript.

## 7. Local model integration

[ModelManager](lib/core/speech/model_manager.dart) checks the pinned multilingual Whisper Tiny INT8 encoder, decoder and token files by length and SHA-256. It downloads missing or invalid assets into temporary files and verifies them before replacement. A valid cache works offline.

[LocalAsrEngine](lib/core/speech/local_asr_engine.dart) runs sherpa-onnx in a Dart isolate. The offline recognizer re-decodes the growing utterance to produce provisional text during speech. Pending partials can be combined when audio arrives faster than decoding. A final decode can reuse the latest nonempty partial from that utterance if the final text is empty.

The simulation setting selects canned text for interface tests. It never calls an external recognition service.

---

## 8. DSP Pipeline

Per audio chunk:

```text
PCM
 ↓
DC / normalization if needed
 ↓
RMS
 ↓
Voice Activity / Silence
 ↓
F0 estimation for voiced segments
 ↓
AudioFeatureSample
```

Data model:

```dart
class AudioFeatureSample {
  final Duration timestamp;

  final double rms;
  final double? f0Hz;

  final bool isVoiced;
}
```

Sampling metrics can be reduced before storage.

Example:

```text
analysis = every 20–50 ms
UI update = every 250–500 ms
DB storage = every 500–1000 ms
```

This avoids unnecessary database growth.

---

## 9. Pitch Detection

Recommended MVP algorithm:

```text
YIN
```

Pipeline:

```text
Audio frame
 ↓
Difference function
 ↓
Cumulative mean normalized difference
 ↓
Threshold search
 ↓
Parabolic interpolation
 ↓
F0
```

Only calculate pitch for voiced frames.

Suggested human speech search ranges can be broad, for example:

```text
70–400 Hz
```

Do not use this range to infer gender.

---

## 10. WPM Calculation

Use finalized transcript words.

Rolling WPM:

```text
words in last N seconds
----------------------- × 60
          N
```

Suggested rolling window:

```text
15 seconds
```

Full-session WPM:

```text
total recognized words / spoken minutes
```

Optionally exclude long silent intervals.

---

## 11. Filler Detection

Normalize:

- lowercase.
- punctuation removal.
- repeated-space collapse.

Support single and multi-word fillers.

Example model:

```dart
class FillerDefinition {
  final String phrase;
  final String language;
}
```

Avoid counting words incorrectly where the same token is meaningful in context.

For MVP, accept approximate rule-based detection.

---

## 12. Pause Detection

Use RMS / VAD state.

State machine:

```text
VOICE
 ↓ silence begins
PENDING_SILENCE
 ↓ exceeds threshold
PAUSE
 ↓ voice resumes
VOICE
```

Store:

```dart
class PauseEvent {
  final Duration start;
  final Duration end;
  final Duration duration;
}
```

---

## 13. Metrics Aggregator

Input streams:

- ASR results.
- Audio feature samples.
- Pause events.

Output:

```dart
class LiveSessionMetrics {
  final Duration duration;
  final double rollingWpm;

  final int fillerCount;
  final int longPauseCount;

  final double? currentPitchHz;
  final double? rollingPitchStdDev;

  final double currentRms;

  final String partialTranscript;
}
```

The aggregator should contain no Flutter widget code.

---

## 14. Feedback Engine

Use deterministic rules first.

```dart
abstract interface class FeedbackRule {
  FeedbackEvent? evaluate(
    LiveSessionMetrics current,
    FeedbackContext context,
  );
}
```

Feedback context stores:

- last warning.
- cooldown.
- recent warning types.

Priority example:

```text
1. Audio failure
2. Long silence
3. Very high speech rate
4. Very low speech rate
5. Very low volume
6. Monotone speech
7. Filler burst
```

---

## 15. State Management

[Riverpod providers](lib/app/providers.dart) supply settings, model readiness, session history and the three engine factories. The [practice controller](lib/features/practice/application/practice_session_controller.dart) requests microphone permission through the capture service.

Practice state:

```dart
sealed class PracticeState {}

class PracticeIdle extends PracticeState {}

class PracticeInitializing extends PracticeState {}

class PracticeRunning extends PracticeState {
  final LiveSessionMetrics metrics;
  final List<TranscriptSegment> transcript;
  final FeedbackEvent? feedback;
}

class PracticeStopping extends PracticeState {}

class PracticeCompleted extends PracticeState {
  final PracticeSession session;
}

class PracticeError extends PracticeState {
  final Object error;
}
```

---

## 16. Concurrency

Never run ASR inference on the Flutter UI isolate.

Possible execution:

```text
UI isolate
   │
   ├── DSP isolate
   │
   └── native ASR worker
```

Important:

- Bounded queues.
- Drop or merge stale metric frames if necessary.
- Do not drop required ASR context arbitrarily.

---

## 17. Persistence

The [Drift schema](lib/core/database/database.dart) and [session repository](lib/core/database/session_repository.dart) define local history and settings. Save the session configuration, final segments, feedback, pause events and roughly one metric snapshot per second in a transaction. Keep engine, model revision and completion metadata in `Sessions.extraJson`. Never persist audio or individual analysis frames.

---

## 18. Error Handling

Handle:

- Microphone permission denied.
- Audio device unavailable.
- Model missing.
- Model failed to initialize.
- ASR worker crash.
- Recording interruption.
- App backgrounded.
- Unsupported sample format.
- Insufficient storage.

The stop flow must always clean up:

```text
audio subscription
ASR worker
DSP worker
file handles
timers
```

---

## 19. Benchmark Hooks

Build benchmark instrumentation into the architecture.

ASR result should allow:

```text
audio_timestamp
inference_started_at
result_received_at
rendered_at
```

This enables measurement of:

```text
Inference latency
End-to-end latency
UI delivery latency
```

---

## 20. Testing Strategy

### Unit Tests

- WPM calculation.
- Filler detection.
- Pause classification.
- Score calculation.
- Feedback cooldown.
- Transcript normalization.

### Integration Tests

- Audio stream → DSP metrics.
- Mock ASR → transcript UI.
- Start/stop session lifecycle.
- Session persistence.

### Golden / Widget Tests

- Live metrics cards.
- Session summary.

### Model Evaluation

Separate scripts/tools may calculate:

- WER.
- CER.
- Latency statistics.

---

## 21. Recommended Development Order

Do not start with native ASR integration.

Build in this order:

```text
Flutter shell
→ microphone
→ mock ASR
→ live transcript UI
→ WPM
→ fillers
→ DSP
→ pitch
→ pause detection
→ local ASR
→ storage
→ summary
→ benchmark
```

This keeps the application usable throughout development.
