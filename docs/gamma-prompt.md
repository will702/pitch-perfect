Create a short, 10-card presentation called "PitchPerfect: Your On-Device Speech Coach". It is a project progress update for a lecturer and classmates (mixed technical and non-technical audience). Tone: clear, confident, honest about what is not finished yet. Style: clean and modern, white or very light background, one deep-blue accent color (#2F5DA8), green for "done", amber for "in progress". One idea per card, short bullets (max 5 per card, max ~12 words each), large text, use icons and simple diagrams instead of paragraphs. Add brief speaker notes to every card. Keep every number exactly as written below; do not invent results, statistics, user numbers or benchmark figures.

---

# PitchPerfect
Real-time speech recognition and delivery coaching, fully on your phone
- Progress update, 29 November 2026
- Flutter app, Android first, works offline

Speaker notes: PitchPerfect listens while you rehearse and coaches how you speak, live, without sending audio to the cloud.

---

# The problem: rehearsing without feedback
- Speaking too fast or too slow
- Filler words: "um", "uh", "like", "jadi", "kayak"
- Long pauses and a monotone voice
- Reading the script, forgetting key points
- For: students, pitch competitors, presenters, young professionals

Speaker notes: Most people practise alone. Nobody tells them their pace jumped to 200 words per minute or that they said "um" twenty times.

---

# The solution: a live coach in your pocket
- Live transcript while you speak (English and Indonesian)
- Live meters: pace, fillers, pauses, pitch, volume
- One short tip at a time, e.g. "Slow down a little"
- Session summary with score and recommendations
- Script mode: checks you covered your key points

Speaker notes: Show the practice flow: set up a session, speak, watch the meters, get a tip, review the summary.

---

# What we measure
Show as a clean table or icon grid:
- Pace (WPM): under 100 slow, 130–170 ideal, over 190 too fast
- Pauses: under 0.3 s normal, 1–3 s intentional, over 3 s long
- Fillers: English and Indonesian word lists
- Pitch variation (YIN algorithm) and relative volume (RMS)
- Tips trigger only on sustained issues, e.g. too fast for 8 s

Speaker notes: Thresholds come from the spec and are configurable. Tips wait for a sustained problem, so the app does not nag.

---

# Transparent delivery score
Show as a donut or bar chart:
- Speech rate 25%
- Filler control 20%
- Pitch variation 20%
- Pause control 15%
- Volume stability 10%
- Script / keyword coverage 10% (redistributed if no script)

Speaker notes: The score is a coaching indicator, not a grade. Every component is explainable.

---

# How it works
Draw a simple left-to-right flow diagram:
Microphone (16 kHz) → Audio capture → [Speech recognition: Whisper-tiny via sherpa-onnx] + [Audio analysis: volume and pitch] → Metrics aggregator → Feedback engine → Practice screen; Metrics → Local database (summaries only)
- Heavy work runs in background isolates, so the UI stays smooth
- Built with Flutter, Riverpod, Drift, sherpa-onnx

Speaker notes: One audio stream feeds two independent engines. Whisper is not a streaming model, so live text comes from re-decoding the current sentence about once per second.

---

# Privacy by design
- 100% on-device: no cloud needed for core features
- Raw microphone audio is never stored
- Only summaries saved: transcript, 1-per-second metrics, pauses, tips
- Speech model downloads once, then works offline

Speaker notes: Practice recordings are personal. Keeping everything local was a hard requirement from day one.

---

# Progress: 10 of 11 milestones built
Show as a timeline or checklist with status colors:
- Done: project setup, mock speech engine, speech metrics, audio analysis, feedback engine, session history, session summary, script mode
- Built, needs real-device test: microphone pipeline, local speech recognition
- In progress: benchmark and evaluation (tools ready, measurements not started)
- Code checks: 29 of 29 automated tests pass, analyzer reports 0 issues

Speaker notes: Everything through milestone 9 is implemented and tested on the development machine. The mic and on-device model still need to be confirmed on a real Android phone.

---

# Next steps
- Run the app on a real Android phone
- Record test speech: quiet, noisy, fast, slow, English, Indonesian
- Measure accuracy (word error rate) and live-text delay (target under 2 seconds)
- Check smooth updates (2–5 per second) and stability over 10+ minute sessions
- Small user study with real presenters

Speaker notes: No accuracy or latency numbers exist yet. These are the targets we will measure against.

---

# Risks and what comes after
Risks:
- Small speech model may struggle with noise and Indonesian
- Live re-decoding is CPU-heavy on low-end phones
- Filler words like "like" or "jadi" are not always fillers
Future: interview mode, AI coaching after a session, slide sync, progress tracking

Closing line: Thank you — questions and feedback welcome.

Speaker notes: Ask the audience for test volunteers and feedback on which tips feel most useful.
