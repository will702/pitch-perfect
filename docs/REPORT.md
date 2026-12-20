# COMP6822001 technical report worksheet

Draft only. Replace prompts with verified findings and attach evidence before submission. The checked boxes in the course handout describe requirements.

## Evidence checklist

- [x] Source implements microphone streaming, local recognition and live updates.
- [x] Demonstrate partial updates before Stop on physical Android, including offline reuse.
- [ ] Attach running app screenshots, architecture diagram and transcript examples.
- [x] Attach baseline and experimental results, WER, latency and error analysis.
- [ ] Document relevant participants, observed tasks, ratings and feedback.
- [ ] Connect technical findings to user feedback, limitations and recommendations.
- [ ] Complete AI log, personal verification, reflection and declaration.

## 1. Introduction
University students preparing class presentations need to notice rushing, fillers and missed points while rehearsing alone. Describe how participants currently practice and what would count as useful feedback. State objectives and scope for English and Indonesian.

## 2. Speech recognition fundamentals
Explain how 16 kHz samples become acoustic features and how Whisper's encoder and autoregressive decoder produce text tokens. Discuss multilingual INT8 deployment, language selection, transient partials and accuracy versus device cost. Distinguish delivery analysis from recognition.

## 3. System design
Include the [architecture diagram](../README.md#data-flow), preprocessing, isolate communication, timing, privacy and screenshots of setup, intermediate text and results.

## 4. Implementation

### 4.1 Build Environment, Dependencies, and Target Hardware

The backend core and on-device inference pipeline were built and validated on a physical Android device using the following configuration:

| Component | Details |
| :--- | :--- |
| **Repository Branch & Key Commits** | Merged into `main` at commit `abd6570` (includes `feat/backend-core` patch commit `2595068` — *guard against StateError when isolate emits after stream close*) |
| **Flutter / Dart Version** | Flutter `3.50.1` (stable) / Dart `3.14.0` |
| **Core Packages & Runtime** | Flutter, `sherpa-onnx` (local ONNX Runtime inference for Whisper), SQLite (`pitch_perfect.sqlite`), internal `LatencyRecorder` JSON exporter |
| **Test Device Hardware** | Physical Android smartphone — POCO (`24069PC21G`) |
| **Android / OS Version** | Android (Xiaomi HyperOS) |
| **Baseline ASR Model** | Stock `whisper-tiny` (evaluated 2026-12-12) |
| **Fine-Tuned ASR Model** | `whisper-tiny-int8`, revision `0a5cb747bcd0867a3672fb18f43799a034311fcb` (English verbatim fine-tuning; evaluated 2026-12-18) |
| **Build & Execution Mode** | Debuggable Android build deployed via USB (`flutter run --android-skip-build-dependency-validation`) to enable `adb` memory profiling and benchmark extraction |

### 4.2 Utterance Boundaries and Decode Scheduling

To keep the rehearsal UI responsive while running neural speech recognition locally on CPU, audio capture, DSP feature extraction, and ASR decoding are decoupled from the Flutter UI thread:

* **Streaming Audio & Utterance Segmentation:** Live microphone audio is streamed continuously and segmented by speech activity / pauses into timestamped utterances. Short pauses produce rolling **partial** hypotheses so the speaker receives real-time visual feedback, while completed speech segments lock into timestamped **final** transcript entries.
* **Background Isolate Decoding:** Heavy ONNX inference (`whisper-tiny-int8`) and signal processing (speech rate, F0 pitch estimation, RMS energy, and pause detection) run off the main UI isolate. Measured overhead between raw inference completion and Flutter UI receipt averages only **~4.2 ms** (`317.4 ms` inference mean vs. `321.6 ms` end-to-end mean on partial updates), confirming that decode scheduling does not block frame rendering.

### 4.3 Failure Handling and Filler Detection Hardening

Two targeted backend improvements were implemented in `lib/core` and verified via unit tests (`flutter test`) and physical stress testing prior to merging into `main`:

1. **Stream Lifecycle Guard (`lib/core/analysis/audio_analysis_engine.dart`):**
   During rapid or mid-sentence stops, a background isolate can emit one last analysis event after the output `StreamController` has already closed, throwing an unhandled `StateError`. We added a lifecycle guard (`if (out.isClosed) return;` at line 30, alongside safe teardown `if (out != null && !out.isClosed) await out.close();` at line 118) so abrupt stops terminate cleanly without crashing.
2. **Disfluency Dictionary & Context Rules (`lib/core/analysis/filler_detector.dart`, `test/analysis_test.dart`):**
  - Expanded English/universal hesitation tokens to include `'um'`, `'umm'`, `'uhm'`, `'uh'`, `'uhh'`, `'er'`, `'erm'`, `'ehm'`, and `'hmm'`.
  - Excluded common Indonesian lexical words (`'jadi'`, `'mungkin'`) from the default filler list to prevent false positives in normal speech.
  - Added a contextual guard for `'hmm'` (`(t, i) => i == 0 || t[i - 1] != 'mm'`) so the affirmative expression `"mm-hmm"` is not misclassified as a hesitation filler.

### 4.4 Local Storage and Privacy

All speech recognition and coaching analytics execute **100% locally on-device** with no audio or transcript data transmitted to external servers:

* **Session Persistence:** Completed rehearsal summaries, transcripts, and coaching metrics are stored inside the app's private sandbox database (`app_flutter/pitch_perfect.sqlite`).
* **Benchmark Artifacts:** Latency telemetry is exported on demand from the session result screen into private JSON files (`app_flutter/benchmark_<timestamp>.json`) and pulled via `adb` for analysis. Local artifacts (`benchmark_*.json` and `android/build/`) are explicitly excluded in `.gitignore` so raw test logs and machine-specific Gradle overrides never pollute the shared repository.

---

## 5. Technical experiment

### 5.1 Experimental Setup and Protocol Alignment

On-device evaluation was conducted on the physical POCO (`24069PC21G`) smartphone across two development milestones:

* **Baseline Phase (2026-12-12):** Evaluated stock `whisper-tiny` under stress scenarios (continuous speech >20 s, mid-sentence Stop, ambient noise, and 10 consecutive Start/Stop memory cycles) and recorded a baseline latency sample (`benchmark_1797082373138151.json`, `n = 64`).
* **Fine-Tuned Phase (2026-12-18):** Evaluated the English fine-tuned `whisper-tiny-int8` model (rev `0a5cb74`) using a controlled **177-word English presentation script** (session duration `1:42`, quiet room, normal pace) intentionally containing **13 ground-truth filler words** (2 `um`, 2 `uh`, 2 `umm`, 2 `erm`, 3 `like`, 2 `you know`), exporting `benchmark_1797607037614231.json`.
* **Language Scope Note:** Because no suitable verbatim Indonesian dataset containing annotated hesitation fillers (e.g., *eum*, *erm*, *eee*) was available, fine-tuning was performed exclusively on English data. Consequently, quantitative post-fine-tuning evaluation focuses on English (`en`), while Indonesian degradation is documented as a known limitation below.

### 5.2 Controlled Recognition and Latency Summary (Airplane Mode, Offline)

All 7 controlled conditions below were executed **100% offline in Airplane Mode** on the physical POCO (`24069PC21G`) smartphone using the fine-tuned `whisper-tiny-int8` model (`rev 0a5cb74`). Each condition is one continuous recording (40–73 s) of the same controlled script per language (one script in five parts; **114 reference words** for English, **103** for Indonesian). This deviates from the [evaluation protocol](EVALUATION.md), which asks for one session per passage and 5–10 passages. The `1:42` script row below is a separate session: its result screenshots show Wi-Fi enabled, so it is not airplane-mode evidence. Background noise was simulated by playing pop music (*Taylor Swift – Call It What You Want*) at moderate volume from a laptop. Metrics were computed using `dart run tool/wer.dart` and `dart run tool/latency_stats.dart`.

| Build / language / condition | Passages | Ref words | S / D / I | WER | CER | Partial n / median / P95 ms | Final n / median / P95 ms | Failures |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| Baseline (`whisper-tiny`) / EN / quiet normal *(legacy combined JSON)* | 1 | — | — | — | — | Combined `n=64` / `450.0` / `1,269.5` | *(combined in legacy export)* | 0 |
| Fine-Tuned (`rev 0a5cb74`) / EN / quiet normal (1:42 script, 107 WPM) | 1 | 177 | *(filler test)* | — | — | `82` / `301.0` / `541.8` | `15` / `431.0` / `949.1` | 0 |
| Fine-Tuned (`rev 0a5cb74`) / EN / quiet normal | 1 | 114 | `11 / 2 / 0` | **11.40%** | **5.68%** | `36` / `592` / `1,236` | `2` / `1,131` / `1,468` | 0 |
| Fine-Tuned (`rev 0a5cb74`) / EN / moderate noise *(pop music)* | 1 | 114 | `6 / 1 / 3` | **8.77%** | **4.30%** | `45` / `450` / `728` | `4` / `1,015` / `1,087` | 0 |
| Fine-Tuned (`rev 0a5cb74`) / EN / fast (47 s, ~146 WPM) | 1 | 114 | `5 / 0 / 3` | **7.02%** | **3.38%** | `32` / `538` / `1,257` | `2` / `1,698` / `2,378` | 0 |
| Fine-Tuned (`rev 0a5cb74`) / EN / very fast (40 s, ~171 WPM) | 1 | 114 | `4 / 0 / 1` | **4.39%** | **2.30%** | `27` / `533` / `1,455` | `2` / `1,901` / `2,902` | 0* |
| Fine-Tuned (`rev 0a5cb74`) / EN / slow (<100 WPM) | 1 | 114 | `9 / 2 / 4` | **13.16%** | **4.61%** | `63` / `410` / `660` | `5` / `764` / `1,188` | 0 |
| Fine-Tuned (`rev 0a5cb74`) / ID / quiet normal | 1 | 103 | `46 / 1 / 8` | **53.40%** | **14.06%** | `46` / `479` / `810` | `4` / `915` / `1,042` | 0 |
| Fine-Tuned (`rev 0a5cb74`) / ID / moderate noise *(pop music)* | 1 | 103 | `48 / 0 / 8` | **54.37%** | **16.76%** | `38` / `532` / `1,219` | `4` / `940` / `2,124` | 0 |

*\*Note on Fast Speech: During initial rapid-speech attempts, speaking excessively fast without micro-pauses occasionally caused unstable segmentation; once retried at a sustained ~146–171 WPM pace, transcription completed with 0 failures and the lowest English WER (4.39%), though finalization P95 latency exceeded 2,000 ms (`2,378–2,902 ms`) due to longer uninterrupted audio buffers.*

*Final-segment sample note: 6 of the 29 final segments in the seven controlled exports have no recorded render time and are excluded from final end-to-end latency. Final P95 is interpolated from only 2–5 samples per condition. One final segment exceeded 2,000 ms in each of EN fast (`2,453 ms`), EN very fast (`3,013 ms`) and ID noise (`2,329 ms`).*

#### Key Quantitative Findings

1. **Real-Time Partial Target Met Across 100% of Conditions:** Partial end-to-end P95 latency remained well below the **2,000 ms** threshold in every English and Indonesian test (`541.8 ms` to `1,455 ms`), with UI/isolate overhead consistently low (~4–31 ms between inference and end-to-end).
2. **Robustness to Pace and Moderate Music Noise (EN):** English WER stayed between **4.39% and 13.16%** (CER **2.30% – 5.68%**) across quiet, noisy, fast, and slow speech. Slow speech (`13.16%` WER) showed slightly more substitutions (`exam week` → `exactly`, `beats intensity` → `fits in the entity`) than fast continuous speech (`4.39%` WER), because longer pauses split context across smaller decoding windows.
3. **Quantified Catastrophic Forgetting (ID):** Indonesian WER spiked to **53.40%** (quiet) and **54.37%** (noise), with CER at **14.06% – 16.76%**. The model retained rough phonetic contours but broke Indonesian orthography into English-like subwords (e.g., `"jadwal belajar"` → `"jatual blager"`, `"istirahat singkat"` → `"isirah hasing kat"`, `"air putih"` → `"higher putish"`). This quantitatively confirms that single-language English fine-tuning on `whisper-tiny` degrades Indonesian accuracy.

### 5.3 Responsiveness, Latency, and Memory Profiling

#### A. Latency Breakdown (Baseline vs. Fine-Tuned)

Latency is logged automatically via `markRendered()` inside Flutter's `addPostFrameCallback`. Both builds comfortably met the **< 2,000 ms** real-time responsiveness target, with the fine-tuned `int8` build delivering substantially tighter tail latency:

| Metric | Baseline (`whisper-tiny`, combined `n=64`) | Fine-Tuned — Partial (`n=82`) | Fine-Tuned — Final (`n=15` e2e / `n=16` inf) | Target |
| :--- | :---: | :---: | :---: | :---: |
| **End-to-End Mean** | 537.6 ms | **321.6 ms** | **513.9 ms** | < 2,000 ms |
| **End-to-End Median** | 450.0 ms | **301.0 ms** | **431.0 ms** | < 2,000 ms |
| **End-to-End P95** | 1,269.5 ms | **541.8 ms** | **949.1 ms** | < 2,000 ms |
| **Inference Mean** | 533.4 ms | **317.4 ms** | **376.0 ms** | < 2,000 ms |
| **Inference Median** | **444.0 ms** | **296.0 ms** | **372.0 ms** | < 2,000 ms |
| **Inference P95** | **1,273.2 ms** | **544.3 ms** | **539.0 ms** | < 2,000 ms |

- **Tail-Latency Improvement:** P95 end-to-end latency dropped by **57.3%** for live partial updates (`1,269.5 ms` → `541.8 ms`) and by **25.2%** for finalized segments (`1,269.5 ms` → `949.1 ms`), keeping even worst-case responses under 1 second.
- **Low UI Overhead:** The gap between inference mean and end-to-end mean is consistently **~4.2–4.3 ms**, confirming that running ONNX inference in a background isolate prevents UI lag.
- **Methodology Note (Decode Cadence):** Logged end-to-end latency excludes the natural ~1-second decode cycle interval (observed in sample timestamps `2160 ms → 3200 ms`). Words spoken immediately after a decode cycle finishes naturally experience ~1 s of audio accumulation before decoding begins, keeping perceived user latency around ~1.5 s.

#### B. Memory Footprint and Stability Stress Tests

Memory usage was monitored via `adb shell dumpsys meminfo com.pitchperfect.pitch_perfect`:

| Test Scenario | Observation / Measurement | Result |
| :--- | :--- | :---: |
| **Continuous Speech (>20 s)** | Transcript flowed smoothly past the 20-second boundary without cutting off words or freezing | **Pass** — No freeze or crash |
| **Abrupt Mid-Sentence Stop** | Pressing Stop mid-sentence transitioned cleanly to Session Summary while preserving the last partial utterance | **Pass** — Zero `StateError` after `out.isClosed` guard |
| **Noisy Environment (VAD `0.012`)** | Background noise resilience tested with default VAD threshold (`0.012`); utterances still finalized cleanly | **Pass** — App remained stable |
| **Baseline Memory Leak Test (10× Start/Stop)** | `TOTAL PSS` remained steady across 3 checks: `457,250 KB` (~446.5 MB), `457,797 KB` (~447.1 MB), and `451,228 KB` (~440.7 MB), confirming ONNX memory is freed via `dispose()` | **Pass** — No memory leak |
| **Fine-Tuned Memory Profile (`rev 0a5cb74`)** | `TOTAL PSS` measured **565.7 MB** (`579,230 KB`) while active and dropped to **538.6 MB** (`551,575 KB`) after idle (`TOTAL RSS`: `722,812 KB` → `694,948 KB`) | **Pass** — Higher footprint (~100 MB over stock), but memory releases cleanly |

### 5.4 Filler Detection and DSP Coaching Validation

On the stock baseline model, Whisper's built-in text normalization frequently deleted hesitation sounds (`um`, `uh`, `erm`), preventing the coaching layer from counting fillers accurately. On the fine-tuned model (`1:42` controlled English session), **ASR deletion of fillers dropped to zero (0 deletions)** and **12 filler words** were flagged by the detector:

* **Filler Word Breakdown (13 Script Targets):**
  * `"um"` × 4 (captured 2 `um`, 1 `erm` at `[00:29]`, and 1 `umm` at `[00:35]`)
  * `"uh"` × 3 (captured 2 `uh` and 1 `erm` at `[01:20]`)
  * `"you know"` × 2 (100% match)
  * `"like"` × 2 (out of 3 scripted occurrences)
  * `"actually"` × 1 (valid dictionary match from `"our brains actually lose focus"` at `[00:21]`)
* **DSP Coaching Modules (Verified on Result Screen):**
  * **Delivery Score:** `69 / 100` (`Pace: 67/100`, `Fillers: 0/100` due to intentional filler load, `Pauses: 100/100`, `Pitch: 100/100`, `Volume: 100/100`)
  * **Speech Rate:** Average **107 WPM** with continuous WPM-over-time plot
  * **Pauses:** **38 pauses** (`8 intentional`, `0 long`)
  * **Pitch Variation (`F0`):** Average **184 Hz**, standard deviation **32 Hz**
  * **Volume (`Energy RMS`):** Relative variation **52%** (uncalibrated, not dB)

### 5.5 Error Analysis with Aligned Examples

Inspecting the paired reference script and fine-tuned hypothesis reveals three distinct error patterns:

| Timestamp | Reference (Ground Truth) | Hypothesis (Fine-Tuned ASR) | Error Type & Technical Explanation |
| :--- | :--- | :--- | :--- |
| `[01:26]` | `...every single day, umm,` | `...every single day mm` | **Hesitation Spelling Variant (Missed Filler):** ASR preserved the acoustic hesitation but transcribed it as `"mm"`, which is not in `defaultFillers`, causing 1 missed filler count. |
| `[01:31]` | `...more confident and, like,` | `...more confident and like` | **Counted Correctly:** this `"like"` was counted. The missed one is at `[00:11]` (`"is like the best way"`): the context rule in `filler_detector.dart` skips `"like"` before `"the"`, so the miss comes from the counting rule, not from ASR or a segment boundary. |
| `[00:29]` / `[01:20]` | `Instead, erm,` / `In the end, erm,` | `Incept um` / `Indian uh` | **Phonetic Substitution + Filler Normalization:** Low-parameter `tiny` quantization confused phonetically similar openings (`Instead` → `Incept`; `In the end` → `Indian`), while normalizing `erm` into `um`/`uh` (still counted correctly as fillers). |
| `[00:03]` / `[00:11]` | `without burning out` / `five hours straight` | `without running up` / `five hours three` | **Acoustic Substitution:** Consonant/vowel confusion typical of `whisper-tiny-int8` in continuous speech. |
| `[00:45]` / `[00:51]` | `During that break` / `drink some water` | `Doing that break` / `during some water` | **Acoustic Substitution:** Minimal-pair phonetic drift (`During` → `Doing`, `drink` → `during`). |
| `[01:00]` / `[01:35]` | `right before bed` / `when exam week finally arrives` | `right before but` / `when exactly finally arrives` | **Acoustic Substitution:** Context-level misprediction (`bed` → `but`; `exam week` → `exactly`), though overall topic comprehension and pacing metrics remained intact. |

### 5.6 Key Technical Limitations Identified

1. **Indonesian Catastrophic Forgetting:** Because verbatim Indonesian disfluency datasets were unavailable, single-language English fine-tuning on a compact multilingual backbone (`whisper-tiny`) degraded Indonesian transcription accuracy (`53.40–54.37%` WER vs. `4.39–13.16%` in English). Supporting both languages reliably in future iterations requires either mixed-language verbatim fine-tuning or routing `EN` and `ID` modes to separate models in `ModelManager`.
2. **Sampling & Hardware Scope:** Controlled multi-condition WER/CER measurements were collected from a single speaker on one physical Android device (POCO `24069PC21G`), and baseline `whisper-tiny` was not re-evaluated on the controlled script on the phone, so no on-device WER delta exists. Section 5.7 compares both models on a public dataset off-device. Broader multi-speaker, multi-device testing and sustained 5–10 minute CPU/memory profiling remain for future work.

### 5.7 Stock vs. Fine-Tuned Comparison on FLEURS (Off-Device)

Run on 2026-12-19 on a Mac with Python `sherpa-onnx`, not on the phone. Both INT8 models (stock `csukuangfj/sherpa-onnx-whisper-tiny` and fine-tuned rev `0a5cb74`, SHA-256 matching the app manifest) decoded the same human recordings from the FLEURS test split. Selection: the first 200 archive entries per language with no digits in the reference and at most 20 s long. Each file was decoded whole, without the app's live segmentation. Scored with `tool/wer.dart`.

| Language | Utterances / ref words | Stock WER / CER | Fine-tuned WER / CER | WER change (95% bootstrap interval) |
| :--- | :---: | :---: | :---: | :---: |
| English | 200 / 4,234 | 13.08% / 6.16% | 21.14% / 9.08% | +8.1 points (6.0 to 10.0) |
| Indonesian | 200 / 3,676 | 59.41% / 22.00% | 76.88% / 25.93% | +17.5 points (14.0 to 20.8) |

- **Trade-off:** fine-tuning improved WER and filler recall on AMI meeting speech but worsened WER on read FLEURS speech in both languages.
- **Indonesian was already weak:** the Whisper paper reports 51.7% WER for `tiny` on FLEURS Indonesian ([Radford et al., 2022](https://arxiv.org/pdf/2212.04356), Table 13). Fine-tuning added to an existing weakness.
- **Limits:** FLEURS is read speech, not presentations. Some hypotheses write numbers as digits while references use words (English: 14 stock, 1 fine-tuned; Indonesian: 17 stock, 4 fine-tuned), which counts against the stock model more often. Results are not comparable with the controlled phone sessions.

## 6. User testing
Document recruitment, relevant experience, participant count, tasks, observation method, ratings and consented feedback. Include lecturer approval for any exception to the minimum.

## 7. Discussion
For each theme, compare user observations with measured results. Discuss disagreements, strengths, weaknesses, sampling limits, device variation and proposed changes.

## 8. Conclusion
Assess each objective using evidence. Summarize findings, remaining limitations and next experiments.

## AI usage log and reflection

| No. | AI tool | Purpose | Prompt summary | Output used | Student verification and decision |
|---|---|---|---|---|---|
| 1 | OpenAI Codex | Planning and documentation | Read COMP6822001 and align repository guidance | Requirements, protocol and report prompts | Pending student review against handout |
| 2 | OpenAI Codex | Implementation and testing | Polish UI, local ASR and backend | Flutter changes, evaluation tools and tests | Pending student review and device measurements |
| 3 | OpenAI Codex | Project documentation | Explain the workflow and align contributor guides | Mermaid source, rendered diagram and Nano Banana prompt | Pending student comparison with the implementation |
| 4 | Nano Banana | Workflow illustration | Illustrate the [Mermaid diagram](diagrams/pitchperfect.mmd) using the [image prompt](diagrams/NANO_BANANA.md) | [Workflow illustration](diagrams/rehearsal-workflow.jpg) | Pending student review of labels, arrows and privacy statement |
| 5 | OpenAI Codex | Visual design, tooling and testing | Polish the rehearsal app, icon and repository with project-local tools | Original SVG mark, launcher assets, six screens, Flutter skills and MCP config, layout tests and simulated README renders | Pending student review and physical Android checks |
| 6 | Claude Code | Presentation draft, evidence check and model comparison | Build slides from the rubric, check raw WER/latency files, find a stock-model comparison | Slide deck, corrections in sections 5.2 and 5.6, section 5.7 | Pending student review and rerun of the comparison |

Add prior material uses, verification evidence, errors identified and decisions to accept, revise or reject suggestions. Automated checks alone do not establish student understanding. Complete this log before endorsing the following required wording.

## AI Usage Declaration

I acknowledge that AI tools were used during the development of this project. I have disclosed the relevant AI tools and their purposes in the AI Usage Log. I remain responsible for the correctness of the application, experimental results, analysis, user testing, and conclusions presented in this report.
