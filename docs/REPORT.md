# COMP6822001 technical report worksheet

Draft only. Replace prompts with verified findings and attach evidence before submission. The checked boxes in the course handout describe requirements.

## Evidence checklist

- [x] Source implements microphone streaming, local recognition and live updates.
- [ ] Demonstrate partial updates before Stop on physical Android, including offline reuse.
- [ ] Attach running app screenshots, architecture diagram and transcript examples.
- [ ] Attach baseline and experimental results, WER, latency and error analysis.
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
Record commit, Flutter/Dart versions, packages, device hardware, Android version, model revision and build mode. Explain utterance boundaries, decode scheduling, failure handling and local storage.

## 5. Technical experiment
Follow the [protocol](EVALUATION.md). Attach anonymized references, hypotheses, substitutions/deletions/insertions, corpus WER/CER and latency statistics. Explain recurring mistakes with aligned examples.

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

Add prior material uses, verification evidence, errors identified and decisions to accept, revise or reject suggestions. Automated checks alone do not establish student understanding. Complete this log before endorsing the following required wording.

## AI Usage Declaration

I acknowledge that AI tools were used during the development of this project. I have disclosed the relevant AI tools and their purposes in the AI Usage Log. I remain responsible for the correctness of the application, experimental results, analysis, user testing, and conclusions presented in this report.
