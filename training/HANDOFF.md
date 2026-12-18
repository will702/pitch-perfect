# Handoff: ASR fine-tuning PitchPerfect

Terakhir diperbarui: 18 Desember 2026. Branch: `feat/asr-finetuning` (belum ada PR, belum masuk `main`).

## 1. Status singkat

Model Whisper-tiny hasil fine-tuning (verbatim um/uh) sudah selesai, diunggah ke Hugging Face, dan app sudah diarahkan mengunduhnya. Statusnya **beta untuk uji tim**, belum final. Yang belum dilakukan ada di bagian 5.

| Item | Lokasi |
|---|---|
| Model publik (int8 sherpa-onnx + checkpoint HF) | https://huggingface.co/alexcsl10/pitchperfect-whisper-tiny-verbatim |
| Kode dan dokumen | https://github.com/will702/pitch-perfect, branch `feat/asr-finetuning` |
| Artefak training asli (Google Drive pemilik) | `MyDrive/pitchperfect_asr/runs/run3-share025/{final,results,sherpa-onnx}` |
| Hasil semua run | `training/results/RUNS.md` |
| Prosedur dan gerbang kelulusan | `training/TRAINING_GUIDE.md` |
| Notebook training | `training/finetune_whisper_tiny.ipynb` |
| Notebook upload ke HF | `training/upload_to_huggingface.ipynb` |

## 2. Model terpilih: run 3 (`AMI_FILLER_SHARE = 0.25`)

Lolos Gerbang 6 (TERIMA), tetapi tipis: filler karangan 0,99 per menit terhadap batas 1,0.

| Kondisi `test` | lexical WER base ke ft | recall base ke ft | precision ft | F ft (per menit) |
|---|---|---|---|---|
| headset_mic | 21,90 ke 14,62 | 1,36 ke 85,42 | 88,73 | 0,60 |
| distant_mic | 54,15 ke 54,62 | 1,49 ke 75,74 | 77,66 | 0,87 |

Hasil lengkap (noise, kecepatan, int8) ada di `RUNS.md`.

## 3. Keterbatasan yang diketahui

- **Hanya bahasa Inggris.** Sesi bahasa Indonesia belum diuji dan kemungkinan buruk.
- **Data latih adalah rapat (AMI), bukan presentasi.** Domain berbeda dari pemakaian app.
- **Mic jauh dan noise berat tidak lebih baik dari model asli.** Noise 5 dB: WER 61,67 ke 68,55 (lebih buruk).
- **int8 turun di mic jauh:** precision 80,5 ke 56,1 dibanding checkpoint HF.
- **Gerbang 7 tidak terpenuhi:** HF vs openai-whisper selisih 4,17% (batas 1%). Logit identik (selisih maksimum 0,0), jadi pemetaan benar. Dicatat di model card.
- **Gerbang 8 belum dikerjakan:** latency dan akurasi di HP belum diukur.
- **8 sampel di notebook bagian 5.2 belum didengar manusia.**
- **Satu slot run dari empat belum terpakai.**

## 4. Perubahan kode yang masuk (semua sudah dipush)

| Commit | Isi |
|---|---|
| `94dc0d1` | `AMI_FILLER_SHARE = 0.25`, README, `RUNS.md` |
| `cad0846` | `lib/core/analysis/filler_detector.dart`: "like" hanya dihitung bila bukan pemakaian normal ("I like it" tidak dihitung), tambah ejaan um/uh, hapus `jadi` dan `mungkin` dari daftar Indonesia. `test/analysis_test.dart` diperbarui |
| `61bb2f3` | `training/upload_to_huggingface.ipynb` |
| `565a130` | Salinan notebook dari Colab (dari pemilik, bukan kode) |
| `8671e4c` | `lib/core/speech/model_manager.dart`: `_defaultBase` menunjuk ke repo HF. Folder model lokal berubah ke `models/whisper-tiny-verbatim`, sehingga perangkat dengan model lama akan mengunduh yang baru |

## 5. Yang harus dikerjakan berikutnya (urut prioritas)

1. **Jalankan `flutter test`.** Flutter tidak ada di mesin yang mengerjakan ini, jadi tes filler yang diubah (`test/analysis_test.dart`) belum pernah dijalankan. Perbaiki bila ada yang gagal.
2. **Uji di HP (Gerbang 8).** Ukur latency partial dan final, lalu bandingkan dengan skrip yang jumlah um/uh-nya diketahui. Pastikan unduhan model dari HF berhasil di perangkat nyata (sekitar 103 MB: decoder 89,8 MB, encoder 12,9 MB, tokens 0,8 MB).
3. **Buat PR `feat/asr-finetuning` ke `main`** setelah poin 1 dan 2 lolos. Cantumkan bagian 3 di deskripsi PR.
4. **Putuskan perilaku bahasa Indonesia.** Model baru hanya Inggris. Opsi: kunci sesi Indonesia ke model lama, atau latih ulang dengan data Indonesia.
5. **Ganti VAD berbasis RMS (ambang 0,012) dengan Silero VAD.** Sudah didukung sherpa-onnx. Biasanya memperbaiki mic jauh dan noise.
6. **Run ke-4 (opsional):** tambah rekaman presentasi tim dan augmentasi noise. Pakai prosedur di `TRAINING_GUIDE.md`.
7. **Fitur edit ala Loom (opsional):** perlu timestamp per kata. Dart sherpa_onnx 1.13.8 punya `enableTokenTimestamps`, tetapi export ONNX Whisper saat ini tidak punya output cross-attention, jadi perlu ekspor yang dimodifikasi (tanpa melatih ulang). **Konflik dengan aturan proyek "jangan simpan audio mentah dari mic"**, tim harus memutuskan dulu.

## 6. Cara memakai model

**Di app:** checkout branch `feat/asr-finetuning`, jalankan app. `ModelManager` mengunduh tiga file dari HF otomatis, tanpa login.

**Manual (sherpa-onnx):**

```
https://huggingface.co/alexcsl10/pitchperfect-whisper-tiny-verbatim/resolve/main/tiny-encoder.int8.onnx
https://huggingface.co/alexcsl10/pitchperfect-whisper-tiny-verbatim/resolve/main/tiny-decoder.int8.onnx
https://huggingface.co/alexcsl10/pitchperfect-whisper-tiny-verbatim/resolve/main/tiny-tokens.txt
```

Checkpoint HF (untuk fine-tune lanjutan) ada di folder `transformers/` pada repo yang sama.

## 7. Cara mengulang training

Ikuti `training/TRAINING_GUIDE.md` dari Tahap A, jalankan `training/finetune_whisper_tiny.ipynb` di Colab (GPU L4 atau T4). Konfigurasi terpilih: `AMI_FILLER_SHARE = 0.25`, `RUN_DIR = .../runs/run3-share025`. Untuk mengunggah ulang model ke HF, jalankan `training/upload_to_huggingface.ipynb` dengan token write milik Anda sendiri (jangan menaruh token di repo atau chat).

## 8. Akses dan kepemilikan

- Repo HF dimiliki akun `alexcsl10`. Tambahkan teman sebagai kolaborator di Settings repo HF bila mereka perlu mengunggah versi baru.
- Artefak training asli ada di Google Drive pemilik. Salin folder `runs/run3-share025` bila perlu cadangan. Isinya juga sudah ada di repo HF.
- Dataset: AMI Meeting Corpus (CC-BY-4.0), atribusi sudah ada di model card. Lisensi model: MIT.
