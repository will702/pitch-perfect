# Hasil fine-tuning (16 Desember 2026)

Runtime: Colab **L4 High-RAM** (panduan menulis T4). Noise: white noise, tanpa augmentasi noise.
Run terpilih: **run 3** (`AMI_FILLER_SHARE = 0.25`). Model ada di Google Drive:
`MyDrive/pitchperfect_asr/runs/run3-share025/` (`final/`, `results/`, `sherpa-onnx/`).
Diunggah (publik) ke https://huggingface.co/alexcsl10/pitchperfect-whisper-tiny-verbatim pada 17 Desember 2026.

## Log eksperimen (blok `val`, 748 utterance, 340 um/uh)

| Run | Yang diubah | best/last step | R | P | F | ΔL (low sampai high) | Putusan Gerbang 6 |
|---|---|---|---|---|---|---|---|
| 1 | default (0.6) | 1500/2500 | 87,94 | 47,46 | 11,04 | -11,41 (-17,28 sampai -6,72) | MENGARANG FILLER |
| 2 | `AMI_FILLER_SHARE = 0.35` | 1500/2500 | 81,76 | 84,24 | 1,14 | -11,82 (-17,54 sampai -7,22) | MENGARANG FILLER |
| 3 | `AMI_FILLER_SHARE = 0.25` | 1250/2250 | 77,65 | 84,08 | 0,99 | -11,66 (-17,45 sampai -6,87) | **TERIMA** |

R = `filler_recall`, P = `filler_precision`, F = `false_fillers_per_min`, ΔL = perubahan `lexical_wer`.
Putusan run 3 **tipis**: F 0,99 terhadap batas 1,0. Baseline R = 1,76 dan `lexical_wer` = 33,76.

## Run 3 pada `test`

| Kondisi | WER base → ft | lexical WER base → ft | recall base → ft | precision ft | F ft |
|---|---|---|---|---|---|
| headset_mic | 24,64 → 14,58 | 21,90 → 14,62 | 1,36 → 85,42 | 88,73 | 0,60 |
| distant_mic | 55,39 → 53,44 | 54,15 → 54,62 | 1,49 → 75,74 | 77,66 | 0,87 |

| Kondisi eksperimen (200 utterance) | WER base → ft | recall base → ft | precision ft |
|---|---|---|---|
| clean | 23,25 → 13,77 | 2,2 → 84,8 | 89,7 |
| noise_20db | 34,76 → 22,23 | 1,1 → 77,2 | 86,6 |
| noise_10db | 57,84 → 47,98 | 3,3 → 78,3 | 83,7 |
| noise_5db | 61,67 → 68,55 | 3,3 → 68,5 | 70,0 |
| fast_1.25x | 84,32 → 41,31 | 4,3 → 68,5 | 85,1 |
| slow_0.8x | 52,44 → 33,57 | 7,6 → 83,7 | 84,6 |

## Export sherpa-onnx int8

| Pemeriksaan | Hasil | Batas panduan |
|---|---|---|
| HF vs openai-whisper, 8 utterance | 4,17% | ≤ 1% (tidak terpenuhi, lihat catatan) |
| WER int8 − HF, headset_mic | 13,38 → 15,62 (+2,24) | ≤ 2; 2 sampai 5 boleh dipakai |
| WER int8 − HF, distant_mic | 55,45 → 44,42 | int8 lebih rendah |
| recall HF − int8 (gabungan 300 utterance) | 82,8 → 78,3 (-4,5) | ≤ 5 |
| precision HF → int8, headset_mic | 90,7 → 86,4 | tidak ada batas |
| precision HF → int8, distant_mic | 80,5 → 56,1 | tidak ada batas |

Catatan 4,17%: logit model HF dan openai-whisper pada audio yang sama identik (selisih maksimum 0,0),
jadi pemetaan bobot benar. Selisih teks berasal dari cara decoding kedua library.

## Keterbatasan

- Kuantisasi int8 menurunkan precision filler pada mic jauh (80,5 → 56,1).
- Mic jauh: kata biasa tidak membaik (`lexical_wer` 54,15 → 54,62).
- `noise_5db`: WER lebih buruk daripada baseline.
- Data latih berupa rapat (AMI), bukan presentasi. Hanya bahasa Inggris.
- 8 sampel di bagian 5.2 belum didengarkan manusia, dan latency di HP belum diukur (Gerbang 8).

## Perbandingan model siap pakai (val)

| Model | recall | rentang 95% | precision | WER |
|---|---|---|---|---|
| whisper-tiny | 2,4 | 0,9–4,2 | 88,9 | 32,36 |
| whisper-tiny.en | 0,9 | 0,0–1,9 | 75,0 | 28,66 |
| nemo-conformer-ctc-small | 45,0 | 38,8–51,1 | 90,0 | 23,72 |
| nemo-fastconformer-480ms | 7,6 | 4,9–10,6 | 100 | 31,96 |

Data: AMI Meeting Corpus (CC-BY-4.0).
