# Fine-tuning ASR (Whisper-tiny) untuk PitchPerfect

`finetune_whisper_tiny.ipynb` adalah notebook Colab yang menjalankan seluruh alur: siapkan data → baseline → perbandingan model siap pakai → fine-tune → evaluasi → export sherpa-onnx int8 → upload.

Model dasar `openai/whisper-tiny` di-fine-tune supaya mentranskrip bahasa Inggris secara **verbatim** (filler `um`/`uh` tetap ditulis). Hasilnya diekspor ke 3 file yang dibaca app: `tiny-encoder.int8.onnx`, `tiny-decoder.int8.onnx`, `tiny-tokens.txt`.

**Yang menjalankan training:** ikuti [TRAINING_GUIDE.md](TRAINING_GUIDE.md). Isinya langkah demi langkah, kriteria lolos, dan keputusan untuk setiap hasil.

---

## 1. Kenapa bahasa Inggris

Fitur deteksi filler di app membutuhkan model yang **menulis** bunyi ragu. Whisper bawaan cenderung membuangnya. Untuk mengubah kebiasaan itu, data training harus berisi transkrip yang menuliskan bunyi ragu.

Audit transkrip **Podcast Homostoria**, satu-satunya dataset publik bahasa Indonesia spontan yang ditemukan dengan lisensi terbuka:

| | Temuan |
|---|---|
| Ukuran | 11,3 jam, 5.163 segmen, ±77 ribu kata, 16 file (episode 09 terbagi 09A/09B) |
| Bunyi ragu (`eh` 37, `em`/`emm` 9, `hmm` 5, `uh` 1, `eee`/`anu`/`um` 0) | **±52 total ≈ 4,6 per jam**. Hampir semuanya dibuang saat transkripsi (dibuat otomatis dengan Transkriptor lalu dirapikan) |
| Kata pengisi (`gitu` 1.314, `jadi` 816, `kayak` 710, `mungkin` 693, `apa ya` 349) | Tetap ditulis |
| Pengulangan kata | 80, tetap ditulis |
| Timestamp | Resolusi 1 detik; 233 segmen > 30 s (3,24 jam tidak terpakai) |

Kalau audio berisi "eh/emm" tetapi labelnya tidak, model justru bisa belajar **menghapus** bunyi ragu. Karena itu Homostoria tidak dipakai, dan notebook hanya memakai AMI.

Sebaliknya, transkrip **AMI Meeting Corpus** memuat `UM`, `UH`, dan `MM-HMM` apa adanya.

---

## 2. Data

| Sumber | Isi | Lisensi | Akses | Peran |
|---|---|---|---|---|
| [AMI Meeting Corpus](https://huggingface.co/datasets/edinburghcstr/ami), `ihm` | Rapat berbahasa Inggris (banyak penutur non-native), mic headset | CC-BY-4.0 | Otomatis (streaming HuggingFace) | **Data utama** train/val/test |
| AMI, `sdm` | Rapat yang sama, satu mic jauh di meja | CC-BY-4.0 | Otomatis | Test kondisi "mikrofon berbeda" |

**Tidak ada data yang perlu diunduh manual.**

**Noise:** tim memutuskan memakai *white noise* untuk kondisi eksperimen, jadi tidak ada rekaman yang perlu disiapkan. Training berjalan tanpa augmentasi noise. Notebook tetap mendukung rekaman asli lewat folder `noise/train/` dan `noise/test/` di `MyDrive/pitchperfect_asr/`, tetapi folder itu dibiarkan kosong.

### Apa yang dilakukan notebook terhadap data
- **AMI train ±10 jam** (`ihm`), 25% di antaranya segmen yang mengandung `UM`/`UH` (dipilih di run 3; 60% membuat model mengarang filler, lihat [results/RUNS.md](results/RUNS.md)).
- **AMI val dan test** masing-masing ±0,75 jam (`ihm`), ditambah test ±0,5 jam dari mic jauh (`sdm`), diambil acak. Split resmi AMI dibagi per rapat.
- **Sebaran rapat:** dataset terurut per rapat, jadi porsi setiap rapat dibatasi (`MAX_MEETING_SHARE`) supaya data mencakup banyak rapat dan penutur.
- Teks huruf kapital diubah ke huruf kecil (kecuali huruf pertama dan "I"). Ejaan filler diseragamkan ke kamus app (`lib/core/analysis/filler_detector.dart`): `umm`/`uhm`/`erm` → `um`, `uhh`/`er` → `uh`.
- **Audit filler:** jumlah filler per jam per split.
- **Pemutar sampel:** 8 segmen acak untuk didengar.

Hasil potongan disimpan di `MyDrive/pitchperfect_asr/cache/`, jadi persiapan data cukup sekali walaupun sesi Colab di-reset.

---

## 3. Menjalankan notebook

1. Buka https://colab.research.google.com → *File → Upload notebook* → pilih `finetune_whisper_tiny.ipynb`.
2. *Runtime → Change runtime type → **T4 GPU***.
3. Jalankan sel dari atas. Sel `drive.mount` akan meminta izin akses Drive.
4. Sesuaikan sel **KONFIGURASI** bila perlu (`AMI_TRAIN_HOURS`, `MAX_STEPS`, `FREEZE_ENCODER`, dan lain-lain).

Setiap sel kode didahului penjelasan markdown: apa yang dilakukan sel itu, kenapa, dan cara membaca hasilnya. Logikanya dipecah menjadi fungsi-fungsi kecil dengan docstring.

**Saran urutan:**
1. Jalankan bagian 1–8 (setup, data, metrik, audit filler, baseline, perbandingan model). Periksa tabel audit dan dengarkan sampelnya.
   Tabel di 8.8 menunjukkan apakah ada model lain yang sudah menulis um/uh, dan 8.9 berisi cara memutuskan langkah berikutnya.
2. Langsung lompat ke bagian 12 dengan `EXPORT_SOURCE = BASE_MODEL` untuk memastikan export ke sherpa-onnx berjalan. WER ONNX harus mendekati WER baseline.
3. Setelah itu baru jalankan training dan evaluasi (bagian 9–11), lalu ulangi bagian 12 dengan `EXPORT_SOURCE = FINAL_MODEL_DIR`.

**Perkiraan waktu (T4):**
- Persiapan data pertama kali: ±20–60 menit, terutama untuk streaming AMI.
- Training 3000 step: kira-kira 30–60 menit.

**Kalau val WER naik terus sementara train loss turun**, model overfitting. Kurangi `MAX_STEPS`, set `FREEZE_ENCODER = True`, atau tambah `AMI_TRAIN_HOURS`. Early stopping juga sudah aktif.

### Evaluasi (sesuai syarat baseline + kondisi eksperimen di guide)

| Kondisi | Sumber | Jenis |
|---|---|---|
| `headset_mic` | AMI test `ihm` | **Baseline** (audio bersih) |
| `distant_mic` | AMI test `sdm` | Nyata: mikrofon berbeda/jauh |
| `noise_20db`, `noise_10db`, `noise_5db` | subset `headset_mic` + white noise ringan, sedang, berat | Sintetis |
| `fast_1.25x`, `slow_0.8x` | subset `headset_mic` dengan tempo diubah | Sintetis |

Metrik: WER, CER, jumlah S/D/I, filler recall/precision (`um`, `uh`), serta RTF model ONNX int8 di CPU.

### Perbandingan model siap pakai (bagian 8.4–8.9)
Tanpa training, empat model int8 dijalankan dengan sherpa-onnx pada audio validasi yang sama: `whisper-tiny` (dipakai app sekarang), `whisper-tiny.en`, NeMo Conformer-CTC small (13 juta parameter), dan NeMo FastConformer streaming 480 ms (114 juta parameter). Yang dibandingkan: filler recall beserta rentang 95%, precision, WER, RTF, dan ukuran file.

Kedua model NeMo punya token `um`/`uh`, tetapi belum ditemukan pengukuran publik yang menunjukkan apakah model itu benar-benar menuliskannya. Bagian ini mengukurnya.

### Output (di `MyDrive/pitchperfect_asr/runs/whisper-tiny-pp/`)
| File | Untuk |
|---|---|
| `results/filler_audit.csv` | Jumlah filler per sumber/split |
| `results/baseline_test.csv`, `baseline_conditions.csv` | Hasil sebelum fine-tune |
| `results/model_comparison.csv`, `model_comparison_outputs.csv` | Perbandingan model siap pakai (alasan pemilihan model) |
| `results/baseline_vs_finetuned_test.csv`, `..._conditions.csv` | Tabel utama perbandingan |
| `results/decision_report.json` | Ringkasan untuk mengambil keputusan, dibaca bersama `TRAINING_GUIDE.md` |
| `results/training_curve.png` | Kurva loss & val WER |
| `results/substitutions_*.csv`, `per_utterance.csv` | Error analysis |
| `results/wer_txt/` | File ref/hyp untuk cek silang dengan `dart run tool/wer.dart` |
| `results/onnx_check.csv` | Hasil model ONNX int8 |
| `final/` | Model HuggingFace hasil fine-tune |
| `sherpa-onnx/` | 3 file model untuk app |

---

## 4. Memasang model ke app

1. Upload 3 file di `sherpa-onnx/` ke repo model HuggingFace milikmu (bagian 13 notebook). Model card berisi atribusi dan lisensi dibuat otomatis.
2. Di `lib/core/speech/model_manager.dart`, ganti `_defaultBase` menjadi
   `https://huggingface.co/<user>/<repo>/resolve/main`.
3. **Clear data app di HP** (atau uninstall), karena model lama di `models/whisper-tiny` tidak akan diunduh ulang selama masih ada.
4. Ukur latency di HP: export benchmark dari layar hasil sesi, lalu `dart run tool/latency_stats.dart`.
5. Lakukan user testing dengan **bahasa Inggris**, karena itulah bahasa yang di-fine-tune.

---

## 5. Lisensi

- **AMI (CC-BY-4.0):** wajib atribusi di laporan dan model card.

---

## 6. Risiko & keterbatasan

- **Mode bahasa Indonesia di app** tetap memakai model yang sama. Karena model hanya di-fine-tune dengan bahasa Inggris, kualitas bahasa Indonesia bisa turun (*catastrophic forgetting*). Notebook ini tidak mengukurnya.
- **AMI berisi rapat, bukan presentasi.** Gaya bicaranya mirip (spontan, ada filler), tapi tidak sama.
- **Kondisi noise dan tempo bersifat sintetis.** Hanya `distant_mic` yang merupakan kondisi rekaman nyata. White noise tidak mewakili kebisingan nyata seperti percakapan di kelas atau kafe, dan model tidak dilatih dengan augmentasi noise.
- **Dataset di HuggingFace bisa berubah.** Notebook bergantung pada nama kolom `text`, `audio`, `meeting_id`, dan `audio_id` di `edinburghcstr/ami`.
- **Script export sherpa-onnx bisa berubah.** Kalau gagal, pakai tag rilis yang sama dengan versi `sherpa_onnx` di `pubspec.lock` (`git clone --branch v1.13.8 ...`).
