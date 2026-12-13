# PitchPerfect contributor guide

This is the shared instruction file for Codex, Claude Code and human contributors. [CLAUDE.md](CLAUDE.md) imports it. Update the shared rules here.

## Start here

- GitHub’s default branch is `main`. Check `git status -sb` and the intended base before editing. Preserve unrelated local changes.
- Read the [README](README.md) for setup and workflows, [SPEC.md](SPEC.md) for product intent and [ARCHITECTURE.md](ARCHITECTURE.md) for design. Inspect the relevant implementation and tests to confirm current behavior. [TASKS.md](TASKS.md) includes historical milestones and a bootstrap prompt.
- [COMP6822001](comp6822001_final_project_guidelines.md) governs assessment. The [evaluation protocol](docs/EVALUATION.md) defines experiments. Track evidence and material AI assistance in the [report worksheet](docs/REPORT.md). Leave student verification pending until the student verifies the work.

## Session contract

[View the system diagram](docs/diagrams/pitchperfect.png) or [edit the Mermaid source](docs/diagrams/pitchperfect.mmd).

| Responsibility | Implementation and invariants |
| --- | --- |
| Session lifecycle | `PracticeSessionController` in `lib/features/practice/application/` owns the sealed practice states, initialization, cancellation, streams, timers, stop and cleanup. Keep business logic out of widgets. |
| Audio | `RecordAudioCaptureService` converts 16 kHz mono PCM16 to Float32 chunks. One broadcast stream feeds recognition and analysis independently. Use chunk end time for elapsed time, metrics and feedback. Wall time supports session dates, stall detection and latency measurement. |
| Recognition | `ModelManager` verifies the pinned encoder, decoder and tokens by size and SHA-256. `LocalAsrEngine` runs multilingual Whisper Tiny INT8 in a sherpa-onnx isolate. No external speech API. Keep the cache usable offline. |
| Utterances | `UtteranceBuffer` keeps up to 300 ms of pre-roll, coalesces partial decodes around a one-second cadence and backs off for slow inference. Finalize after 700 ms of silence, at 20 seconds or on flush. Preserve boundary samples. An empty final can reuse only the current utterance’s last partial. |
| Voice analysis | `IsolateAudioAnalysisEngine` runs `FrameAnalyzer` with a 1,024-sample window and 512-sample hop. It emits RMS, YIN pitch and a voiced flag. Keep analysis, metrics and feedback independent of Flutter widgets. |
| Coaching | `MetricsAggregator` combines both streams. The controller ticks every 250 ms and records snapshots about once a second. `FeedbackEngine` prioritizes by rule order, displays one tip and applies 10-second global and 30-second per-type cooldowns. Microphone failure can override a tip. |
| Stop | Stop capture, drain both workers and mark a timeout after 10 seconds as incomplete. Ignore late state changes while stopping. Always run cleanup, including on errors. Calculate coverage and the heuristic in `lib/core/analysis/scoring.dart` before saving. Redistribute the coverage weight when absent. |
| Storage | `SessionRepository` uses Drift for session configuration, final transcript segments, metric snapshots, pause and feedback events. `Sessions.extraJson` holds engine, model revision and completion metadata. Use the Drift settings table. Never persist microphone audio or raw analysis frames. |
| Benchmarks | `LatencyRecorder` anchors timing to the first audio chunk. Preserve the post-frame hook and report partial and final results separately. Missing render times remain unknown. Exclude simulation and incomplete sessions from benchmark evidence. |

## Change and verify

Use Riverpod 3 providers in `lib/app/providers.dart` to swap capture, recognition and analysis in tests. See [session flow tests](test/session_flow_test.dart) and [buffer and benchmark tests](test/reliability_test.dart). Keep changes scoped and add a regression test for fixes.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

- For a focused pitch check, run `flutter test test/analysis_test.dart --plain-name "YIN"`.
- For Drift schema changes, handle migration and run `dart run build_runner build`. Commit the regenerated `lib/core/database/database.g.dart`. Preserve the transcript column `body` and row name `TranscriptRow` to avoid naming collisions.
- When the workflow changes, update the README, [Mermaid diagram and PNG](ARCHITECTURE.md#2-high-level-architecture) together. Keep generated artwork clearly separate from screenshots and measured evidence.
- Check live microphone behavior and local inference on physical Android. Record what was actually tested and what remains unverified. Never invent WER, latency, participants or feedback.

## Design tools

Run `flutter pub get` from the checkout with Flutter and Dart on PATH. Open the
trusted project in Codex or Claude Code and enable the project Dart MCP server
when prompted. Both configurations use `dart mcp-server` from the SDK.
No global CLI or agent installation is needed.

The shared skills live in `.agents/skills` with relative links in `.claude/skills`.
Check out with symlink support. The four Flutter skills are vendored unchanged
from [flutter/agent-plugins](https://github.com/flutter/agent-plugins/tree/ff6d472ee66dbed566c4500edee460c94fde0a02/skills)
under the [Flutter license](.agents/FLUTTER-LICENSE). To update, review and copy
the same four directories from a single revision and update the link and license.
Follow [PitchPerfect design](.agents/skills/pitchperfect-design/SKILL.md) for UI work.
