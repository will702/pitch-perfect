# PitchPerfect

University students can rehearse an English or Indonesian presentation on Android, see words appear as they speak, and review pace, fillers, pauses and missed points. The delivery score is a coaching heuristic. Recognition accuracy is evaluated separately.

## Run locally

Install Flutter with Dart 3.12 or newer, the Android SDK and a physical Android device with debugging enabled.

```sh
flutter pub get
flutter run
```

Choose Start practice, select a language and a mode, then grant microphone access. The first local session downloads about 104 MB of multilingual Whisper Tiny INT8 weights and tokens. Subsequent sessions use the verified cache offline. Simulation in Settings produces canned text and is for interface testing only.

## Data flow

```mermaid
flowchart LR
  Mic[16 kHz mono PCM] --> ASR[Local Whisper isolate]
  Mic --> DSP[Pitch and RMS isolate]
  ASR -->|Partial and final text| Controller[Practice controller]
  DSP --> Controller
  Controller --> UI[Live transcript and coaching]
  Controller -->|On stop| DB[(Local Drift history)]
```

The app retains session details including scripts, keywords, final text, feedback and aggregate metrics. It never saves microphone audio. Swipe a history entry to delete it.

## Engineering and assessment

Run `flutter analyze`, `flutter test` and `flutter build apk --debug`. Device verification and user research are separate steps.

- [Course requirements](comp6822001_final_project_guidelines.md) govern assessment.
- [Product](SPEC.md), [architecture](ARCHITECTURE.md) and [tasks](TASKS.md) guide implementation.
- [Evaluation protocol](docs/EVALUATION.md) and [report worksheet](docs/REPORT.md) track evidence, AI use and outstanding work.
