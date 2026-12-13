# Nano Banana prompt for the PitchPerfect workflow

Attach [pitchperfect.png](pitchperfect.png) as the layout reference and paste the prompt below. The [Mermaid source](pitchperfect.mmd) defines the actual connections. The [README](../../README.md#data-flow) links to the earlier [illustrated version](rehearsal-workflow.jpg).

## Copy this prompt

```text
Create a 2400 × 1800 landscape technical illustration for the GitHub README of PitchPerfect, an Android app for university students rehearsing presentations. Use the attached diagram as the reference for every connection. Keep the result legible at 850 pixels wide.

Set the title “PitchPerfect” at the top left and the subtitle “How a rehearsal works on your phone” beneath it. Draw a small original line illustration of a student speaking toward a phone at the upper right. Use a quiet off-white background (#F7FBFA), deep teal (#064E49), mint (#D4F4E9), pale blue (#E0EFFB) and warm cream (#FFF1CD). Use a clean sans-serif typeface, high contrast, generous margins and consistent rounded rectangles. Use flat vector shapes and small line icons. Keep the diagram dominant.

Arrange exactly seven boxes in four rows. Use the quoted text exactly. Inside each box put the first phrase in bold and the second phrase beneath it.

Row 1, centered, deep teal with white text
“Microphone” / “16 kHz mono · PCM16 to Float32”

Row 2, two parallel boxes
Left, mint, speech bubble icon. “Speech recognition” / “Whisper Tiny INT8”
Right, blue, waveform icon. “Voice analysis” / “Energy and pitch”

Row 3, centered, deep teal with white text
“Practice session controller” / “Metrics and feedback rules”

Row 4, three boxes from left to right
Mint. “While speaking” / “Live transcript and coaching”
Cream. “After Stop” / “Finish analysis and score delivery”
Cream. “Local history” / “Final text, metrics and feedback”

Draw exactly seven directional arrows. Split the microphone into both row 2 boxes. Connect each row 2 box to the controller. Draw separate arrows from the controller to “While speaking” and “After Stop”. Draw one horizontal arrow from “After Stop” to “Local history”. Leave the live view as an endpoint. Keep all arrows clear of text.

Add the footer “Speech stays on device. Raw audio is never saved.” Do not add clouds, remote servers, upload arrows, fake app screenshots, sample scores, user ratings, performance claims, watermarks or any other text.
```

## Before publishing

Check spelling, all seven arrows, the two parallel workers and the path from Stop to history against the Mermaid source. Label any published variant as an AI-assisted illustration and record its use and verification in the [AI usage log](../REPORT.md#ai-usage-log-and-reflection). Use real screenshots for course evidence.
