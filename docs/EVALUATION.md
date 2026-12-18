# Evaluation protocol

## Controlled recognition test

Use a physical Android device with local Whisper enabled. Log build commit, model revision, phone, Android version, microphone distance, speaker ID, room, playback level and date. After model setup, switch to airplane mode and confirm partial text changes before stopping. Capture screenshots with consent.

For each language (English, Indonesian), prepare 5–10 short presentation passages of 15–40 seconds with manually verified verbatim references. Use the same speakers, passages, device and placement across conditions. Alternate condition order. Compare quiet normal speech with moderate background noise at normal pace, then fast (>180 WPM) and slow (<100 WPM) speech in quiet. Record actual pace and noise source. Compare the original and revised builds under matched conditions before claiming improvements.

Use one session per passage. Copy final text without timestamps into one hypothesis line per reference. Keep a blank hypothesis for missed speech. Document failed or incomplete sessions separately. Exclude simulation. Do not commit identifiable transcripts or raw audio.

```sh
dart run tool/wer.dart ref_quiet_en.txt hyp_quiet_en.txt
dart run tool/latency_stats.dart benchmark_*.json
```

Run separately per build, language and condition. WER = (substitutions + deletions + insertions) / reference words. CER uses normalized characters. Inspect paired lines and classify examples by error type, proper names, terminology, pace and noise.

| Build / language / condition | Passages | Ref words | S / D / I | WER | CER | Partial n / median / P95 ms | Final n / median / P95 ms | Failures |
|---|---|---|---|---|---|---|---|---|

## Responsiveness

Export benchmark JSON from the result screen immediately after each run. Retrieve benchmark_<id>.json from app documents using Android Studio Device Explorer on a debuggable build. Group files before running the CLI. Legacy exports without metadata require manual provenance checks.

Inference measures decode start to app receipt. End-to-end estimates the delay from the last included audio sample to the Flutter frame callback, anchored to the first chunk. It excludes speech accumulation before that sample and physical display latency. Missing renders are unknown. Record time to first visible partial separately with an external stopwatch. Report count, mean, median and P95 separately by result kind. Test the existing under-two-second partial target. Profile CPU, memory at 1/5/10 minutes and dropped frames during sustained speech.

## Moderated study

Recruit at least five real university students preparing presentations unless the lecturer approves an exception. Obtain consent, assign anonymous IDs and record language and presentation experience. Ask each to set up a 2–3 minute rehearsal, speak with key points, review earlier text, return to live, stop and locate one improvement in history. Observe hesitation, errors, missed words, lag and assistance.

Rate each item from 1 (very poor) to 5 (excellent). Ask what helped, what distracted them and what they would change.

| ID | Ease | Responsiveness | Transcript quality | Coaching usefulness | Satisfaction | Observations and feedback |
|---|---|---|---|---|---|---|

Report counts, means and spread. For each recurring theme link a specific observation to WER, error examples or timing data, note conflicting evidence and justify the recommended change. Leave tables empty until measured.
