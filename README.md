<img src="assets/brand/icon.png" width="72" alt="PitchPerfect waveform mark">

# PitchPerfect

Rehearse a presentation in **English or Indonesian**. Follow the live transcript, catch changes in pace and review missed points after you finish. Speech recognition runs on your phone, even offline after the first model download.

[Run locally](#run-locally) · [Practice modes](#practice-workflow) · [System diagram](#data-flow) · [Evaluation](docs/EVALUATION.md) · [Contributing](AGENTS.md)

<p>
  <img src="docs/screens/home-light.png" width="32%" alt="Home with the latest rehearsal">
  <img src="docs/screens/practice-light.png" width="32%" alt="Live transcript with a pause reminder">
  <img src="docs/screens/review-light.png" width="32%" alt="Delivery review and pace chart">
</p>

<details>
<summary>View dark mode</summary>

<p>
  <img src="docs/screens/home-dark.png" width="32%" alt="Home in dark mode">
  <img src="docs/screens/practice-dark.png" width="32%" alt="Live transcript in dark mode">
  <img src="docs/screens/review-dark.png" width="32%" alt="Delivery review in dark mode">
</p>
</details>

*Flutter rendered these screens with a [simulated rehearsal](tool/previews_test.dart). All transcript text, scores and chart values are fictional.*

## Practice workflow

```mermaid
flowchart LR
  Setup["Choose language<br/>and mode"] --> Ready["Allow microphone<br/>and prepare model"]
  Ready --> Live["Speak and follow<br/>the live transcript"]
  Live -->|Stop practice| Review["Review delivery<br/>and missed points"]
  Review --> History["Reopen from<br/>practice history"]
```

| Mode | Try it when you want to… | What to set up |
| --- | --- | --- |
| Free | Practice an explanation in your own words | Optionally add key points |
| Script | Check which parts of a prepared talk you covered | Paste the script |
| Pitch | Fit a presentation into a time limit | Choose a target of 1–5 minutes |

For a first rehearsal, choose **Free** and add `problem, solution, impact` as key points. Speak for a minute. Scroll up to review earlier words, tap **Return to live**, then **Stop practice**. Look for missed points and choose one recommendation for your next attempt.

## Run locally

Use Flutter with Dart 3.12 or newer, the Android SDK and a physical Android device with USB debugging enabled. Run these commands from the repository root.

```sh
flutter pub get
flutter devices
flutter run
```

1. Open **Settings** and leave **On-device Whisper recognition** enabled. Switching it off produces simulated text for UI testing.
2. Choose **Start rehearsal**, configure the session, tap **Start practice** and grant microphone access. The first local session downloads about 104 MB of model files. Allow the download and checksum verification to finish.
3. Once the app shows **Ready offline**, you can practice without a network connection. If setup fails, check microphone permission, storage and connectivity, then retry.

## Data flow

![Microphone audio feeds Whisper speech recognition and voice analysis in parallel. The session controller provides live coaching, then scores delivery and saves results locally after Stop.](docs/diagrams/rehearsal-workflow.jpg)

Illustrated with Nano Banana using the [Mermaid diagram](docs/diagrams/pitchperfect.png) and [image prompt](docs/diagrams/NANO_BANANA.md).

[Editable Mermaid source](docs/diagrams/pitchperfect.mmd) · [Architecture and rendering instructions](ARCHITECTURE.md#2-high-level-architecture)

**While you speak**, the app converts microphone samples into a shared audio stream. One Dart isolate runs multilingual Whisper Tiny INT8 through sherpa-onnx. It reprocesses the current utterance to update provisional words. A second isolate measures voice energy and pitch. Both feed the session controller, which updates the transcript, pace, fillers, pauses and coaching tip.

**When you stop**, the controller waits for both workers, calculates coverage and a delivery score, and saves the session. If the workers time out, results are marked incomplete. The score is a coaching indicator. Use word error rate (WER) to assess transcription accuracy.

**Privacy.** Speech recognition runs on the device. The app never saves raw microphone audio. Local Drift history can contain session titles, scripts, key points, final transcript segments, metrics, pauses and feedback. Swipe left on a history entry and confirm to delete it. Exported benchmark files are separate.

## Verify a change

```sh
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`. Automated tests exercise audio buffering, session state, persistence, metrics and layouts. Check microphone capture, live partials and offline recognition on a physical Android device.

For evaluation, export latency JSON from the results of a complete local session. Use **Copy without timestamps** for the hypothesis text. Compare it with a verified reference, one passage per line. Keep blank hypotheses aligned.

```sh
dart run tool/wer.dart ref.txt hyp.txt
dart run tool/latency_stats.dart benchmark_*.json
```

## Design assets

The [waveform mark](assets/brand/mark.svg) is the source for the launcher and splash screens. Run `sh tool/brand.sh` with ImageMagick 7 after `flutter pub get` to rebuild the assets. Android uses the pinned Icons Launcher CLI. Xcode generates the iOS sizes from one opaque icon.

The app bundles [Manrope](https://github.com/googlefonts/manrope) under the [SIL Open Font License](assets/fonts/OFL.txt). To refresh the previews, run `flutter test tool/previews_test.dart --update-goldens` and inspect both themes. See [Design tools](AGENTS.md#design-tools) for project-local skills and MCP setup.

## Project references

| Question | Reference |
| --- | --- |
| What should the app do? | [Product specification](SPEC.md) and [milestones](TASKS.md) |
| How is the current system built? | [Shared engineering guide](AGENTS.md) and [architecture](ARCHITECTURE.md) |
| What does COMP6822001 require? | [Final project guidelines](comp6822001_final_project_guidelines.md) |
| How do we measure accuracy and responsiveness? | [Technical experiments and user study](docs/EVALUATION.md) |
| What evidence is still needed? | [Report checklist and AI usage log](docs/REPORT.md) |

The course requires real target-user feedback from at least five participants unless the lecturer approves an exception. Keep measured results, observations and student verification distinct from simulated examples.
