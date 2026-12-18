# Panduan training ASR PitchPerfect dan pengambilan keputusan

Panduan ini untuk **orang yang menjalankan training** dan **AI yang membantunya menganalisis hasil**. Ikuti urutannya dari Tahap A sampai F. Di setiap tahap ada **Gerbang** (*gate*): pemeriksaan yang harus dilewati sebelum lanjut.

| Dokumen | Isi |
|---|---|
| `training/finetune_whisper_tiny.ipynb` | Kode yang dijalankan. Nomor "bagian" di panduan ini merujuk ke notebook |
| `training/README.md` | Alasan memilih data, lisensi, daftar file output |
| `training/TRAINING_GUIDE.md` (file ini) | Apa yang dilakukan, dan keputusan untuk setiap kemungkinan hasil |

> **Untuk AI:** mulai dari [bagian 11](#11-instruksi-untuk-ai). Aturan di sana mengikat cara kamu membaca hasil.

**Status:** sudah dijalankan penuh di Colab (L4) pada 16 Desember 2026. Run 3 terpilih; angka lengkap ada di [results/RUNS.md](results/RUNS.md).

---

## 1. Konteks singkat

- PitchPerfect adalah app latihan presentasi. App mentranskrip suara langsung di HP, lalu menghitung filler dari **teks** transkrip.
- Whisper-tiny bawaan cenderung membuang "um" dan "uh". Kalau tidak tertulis, app tidak bisa menghitungnya.
- **Tujuan training:** Whisper-tiny menulis "um/uh" apa adanya, **tanpa** merusak pengenalan kata lain.
- Dosen mewajibkan model ASR di-fine-tune. Jadi walaupun ada model siap pakai yang bagus, tetap harus ada proses fine-tuning.
- Fokusnya bahasa Inggris.

### Istilah

| Istilah | Arti |
|---|---|
| **Filler** (di panduan ini) | Hanya `um` dan `uh`. Kata seperti "like" dan "actually" tidak termasuk metrik |
| **Baseline** | Whisper-tiny asli, sebelum di-fine-tune |
| **`val`** | Data validasi. Dipakai untuk **mengambil keputusan** |
| **`test`** | Data test. Hanya untuk **dilaporkan**, tidak untuk memilih model atau setelan |
| **Rentang 95%** | Kisaran nilai yang masuk akal. Kalau rentang suatu *perubahan* melewati 0, perubahan itu belum meyakinkan |
| **Run** | Satu kali training dengan satu set konfigurasi |

### Aturan main

1. **Jangan mengarang angka.** Guide dosen menganggap hasil eksperimen palsu sebagai pelanggaran berat. Kalau belum diukur, tulis "belum diukur".
2. **Ubah satu hal per run.** Kalau dua setelan diubah sekaligus, kita tidak tahu mana yang berpengaruh.
3. **Putuskan dari `val`, laporkan dari `test`.**
4. **Maksimal 4 run:** 1 run awal + 3 perbaikan. Setelah itu pilih yang terbaik dan lanjut.
5. **Catat setiap run** di [tabel log](#9-log-eksperimen), termasuk yang gagal.

---

## 2. Tahap A: Persiapan

- [ ] Akun Google dengan ruang Drive kosong sekitar **10 GB** (perkiraan: audio ±1,5 GB, checkpoint ±0,5 GB per buah). Checkpoint lama yang dihapus bisa menumpuk di Trash Drive, jadi kosongkan kalau Drive penuh.
- [ ] Buka notebook di Colab: [tautan langsung](https://colab.research.google.com/github/will702/pitch-perfect/blob/feat/asr-finetuning/training/finetune_whisper_tiny.ipynb), lalu *File → Save a copy in Drive*.
- [ ] *Runtime → Change runtime type → **T4 GPU***.
- [ ] Pastikan folder `MyDrive/pitchperfect_asr/noise/` **kosong atau tidak ada**, di semua run.

> **Keputusan tim: noise memakai *white noise*.** Tidak perlu menyiapkan rekaman apa pun. Akibatnya:
> - kondisi `noise_20db`, `noise_10db`, dan `noise_5db` diuji dengan white noise buatan;
> - training berjalan **tanpa** augmentasi noise, jadi model tidak dilatih menghadapi noise.
>
> Bagian 7.1 harus mencetak `0 file` untuk noise training **dan** noise test. Kalau tidak 0, kosongkan folder itu, lalu jalankan ulang bagian 7.

Jangan ubah konfigurasi (bagian 1.5) untuk run pertama.

---

## 3. Tahap B: Data, baseline, dan perbandingan model (bagian 1–8)

Jalankan sel dari atas **sampai bagian 8.9, lalu berhenti**. Belum ada training di tahap ini.

### Gerbang 1: apakah datanya benar?

| Periksa | Lokasi | Lolos bila | Kalau tidak lolos |
|---|---|---|---|
| Jumlah jam | Tabel 2.3 | Mendekati kuota: train 10, val 0,75, test 0,75 (`headset_mic`) dan 0,5 (`distant_mic`) | Jam kurang berarti batas per rapat terlalu ketat. Naikkan `MAX_MEETING_SHARE` untuk split itu, hapus folder split itu di `cache/ami/`, ulangi 2.3 |
| Sebaran rapat | Kolom `meetings`, 2.3 | val ≥ 12, test ≥ 12, train ≥ 45 | Pastikan notebook versi terbaru (ada `MAX_MEETING_SHARE` di 1.5) dan cache lama sudah dihapus |
| Jumlah filler val | `um` + `uh` di tabel 5.1 | ≥ 200 | Naikkan `AMI_EVAL_HOURS` ke 1,0 **sebelum** training pertama. Setelah itu jangan diubah lagi |
| Filler di train | `pct_utt_with_filler`, 5.1 | Jelas lebih tinggi di train daripada val | `AMI_FILLER_SHARE` tidak bekerja. Berhenti dan periksa 2.2 |
| Dengarkan 8 sampel | 5.2 | Teks cocok dengan audio, dan "um/uh" yang terdengar memang tertulis | 1 sampel meleset: dengarkan 20 sampel lagi. Lebih dari 10% meleset: berhenti, datanya bermasalah |

**Tidak boleh lanjut** kalau sampel audio tidak cocok dengan teks. Semua hasil setelahnya jadi tidak bermakna.

### Gerbang 2: apakah baseline masuk akal?

Lihat tabel 8.2. (Di `decision_report.json`: `val.baseline` untuk `headset_mic`, dan `test.distant_mic.baseline` untuk mic jauh.)

| Hasil | Arti | Tindakan |
|---|---|---|
| `filler_recall` `headset_mic` < 25% | Sesuai dugaan: Whisper membuang filler | Lanjut |
| `filler_recall` 25–42% | Whisper sudah menulis sebagian filler; ruang perbaikan lebih kecil | Lanjut |
| `filler_recall` > 42% | Di luar dugaan | Baca contoh di 8.3. Kalau memang benar, fine-tuning tetap dilakukan (syarat dosen), tetapi tujuannya bergeser ke WER |
| WER `headset_mic` > 60% | Kemungkinan besar ada kesalahan teknis (audio rusak, teks tertukar) | Berhenti, periksa 8.3 dan dengarkan audionya |
| WER `distant_mic` lebih tinggi dari `headset_mic` | Wajar, mic-nya jauh | Lanjut |
| WER `distant_mic` lebih rendah dari `headset_mic` | Mencurigakan | Periksa apakah kondisi tertukar |

### Gerbang 3: tetap di Whisper-tiny atau pindah model?

**Langkah 1: periksa 8.7.** Kalau ada model bertanda `PERIKSA CARA MEMUAT MODEL`, abaikan model itu di langkah berikutnya sampai diperbaiki.

**Langkah 2: baca tabel 8.8.** Pakai baris **pertama** yang cocok:

| # | Kondisi di tabel 8.8 | Keputusan |
|---|---|---|
| 1 | Ada model NeMo dengan batas **bawah** `recall_95%` > 42, **dan** `filler_precision` ≥ 70, **dan** WER paling banyak 3 poin di atas `whisper-tiny` | **Kandidat kuat.** Tetap jalankan run pertama Whisper-tiny (Tahap D) sebagai pembanding, dan bahas rute NeMo dengan tim ([bagian 8](#8-rencana-cadangan)) |
| 2 | Ada model NeMo dengan `filler_recall` 25–42, atau recall tinggi tetapi precision/WER tidak memenuhi syarat #1 | Lanjut Whisper-tiny. Catat NeMo sebagai cadangan |
| 3 | `whisper-tiny.en` punya WER ≥ 3 poin lebih rendah dari `whisper-tiny` | Lanjut run pertama dengan `whisper-tiny`. `whisper-tiny.en` menjadi opsi perbaikan P7 |
| 4 | Semua `filler_recall` < 25 | Lanjut Whisper-tiny. Ini bukti bahwa fine-tuning memang diperlukan; simpan untuk laporan |

Baris 3 bisa berlaku bersamaan dengan baris 2 atau 4.

**Kenapa tidak langsung pindah ke NeMo walaupun hasilnya bagus?** Pindah model berarti notebook training baru, proses export baru, dan perubahan kode ASR di app. Whisper-tiny yang sudah di-fine-tune memastikan selalu ada hasil yang bisa diserahkan.

---

## 4. Tahap C: Uji coba export sebelum training

Export adalah bagian yang paling sering bermasalah. Uji dulu dengan model asli, supaya waktu training tidak terbuang.

1. Di bagian 12.3, set `EXPORT_SOURCE = BASE_MODEL`.
2. Jalankan bagian **12.1 sampai 12.7**. **Jangan** jalankan 12.8, karena model asli akan tersimpan di folder hasil.
3. Kembalikan `EXPORT_SOURCE = FINAL_MODEL_DIR`.
4. *Runtime → Restart session*, lalu jalankan lagi bagian 1–8. Data diambil dari cache. Bagian 8.4–8.9 boleh dilewati.

### Gerbang 4: apakah export bekerja?

| Periksa | Lolos bila | Kalau tidak lolos |
|---|---|---|
| Selisih HF vs openai-whisper (12.4) | ≤ 1% | Pemetaan nama bobot salah. Jangan training dulu, perbaiki 12.2–12.3 |
| WER ONNX int8 − WER HF (12.7) | ≤ 2 poin | 2–5 poin: boleh lanjut training, tetapi periksa kuantisasi. > 5 poin: perbaiki dulu |

---

## 5. Tahap D: Training (bagian 9–11)

1. Jalankan bagian 9, lalu 10. Jangan tutup tab Colab.
2. Pantau log setiap `EVAL_STEPS` (250 step).
3. Setelah selesai, jalankan bagian 11 sampai **11.7**. Hasil utamanya `decision_report.json` di `MyDrive/pitchperfect_asr/runs/<nama run>/results/`.

### Kapan training harus dihentikan di tengah jalan

| Gejala | Tindakan |
|---|---|
| `loss` menjadi `nan` atau 0.0 terus-menerus | Hentikan. Set `LEARNING_RATE = 5e-6`, ulangi. Kalau masih terjadi, set `fp16=False` di 10.3 |
| `loss` train tidak turun sama sekali sampai step 500 | Hentikan. Periksa contoh label di 6.1 dan audio di 5.2 |
| WER validasi melonjak di atas 100% | Model mengulang-ulang kata. Tunggu satu evaluasi lagi; kalau tetap, hentikan dan pakai P5 |
| `filler_recall` masih rendah di step 250–500 | **Jangan dihentikan.** Ini masih awal |

### Gerbang 5: apakah training-nya sehat?

Pakai `training` di `decision_report.json`. `best_step` adalah step dengan `eval_loss` terendah, dan itulah model yang disimpan.

| # | Pola | Diagnosis | Tindak lanjut |
|---|---|---|---|
| 1 | `best_step` = `last_step` = `MAX_STEPS` | **Belum selesai belajar**: val loss masih turun saat dihentikan | Nilai dulu di Gerbang 6. Kalau belum "TERIMA", pakai P1 |
| 2 | `best_step` ≤ 35% dari `last_step`, dan `eval_loss` terakhir ≥ 5% lebih tinggi dari yang terendah | **Overfitting dini** | Nilai dulu di Gerbang 6. Kalau belum "TERIMA", pakai P2 |
| 3 | `val_filler_recall` di evaluasi terakhir ≥ 10 poin lebih tinggi daripada di `best_step`, dan `val_wer`-nya tidak lebih buruk | **Checkpoint terbaik menurut loss bukan yang terbaik untuk filler** | Catat. Kalau recall menjadi masalah di Gerbang 6, pakai P3 |
| 4 | Selain itu | Sehat | Lanjut |

Hitung juga jumlah epoch: `best_step ÷ data.steps_per_epoch`. Di bawah 1 epoch berarti model belum melihat seluruh data.

Pola 3 memakai `training.history`, yang diukur pada maksimal 300 utterance validasi. Angkanya lebih kasar daripada blok `val`.

---

## 6. Tahap E: Menilai hasil

Ini keputusan terpenting. Semua angka diambil dari `decision_report.json`, blok **`val`**.

### 6.1 Angka yang dipakai

| Simbol | Field | Menjawab |
|---|---|---|
| **R** | `val.finetuned.filler_recall` | Berapa persen "um/uh" yang tertulis? |
| **P** | `val.finetuned.filler_precision` | Dari yang ditulis, berapa persen yang benar? |
| **F** | `val.finetuned.false_fillers_per_min` | Berapa filler karangan per menit? |
| **ΔL** | `val.change.lexical_wer` (`change`, `low`, `high`) | Apakah kata **selain** filler jadi lebih buruk? Positif = memburuk |
| **ΔR** | `val.change.filler_recall` | Seberapa besar kenaikan recall? |
| **Ra** | `val.finetuned.filler_recall_any` | Recall bila um dan uh dianggap sama |
| **K** | `val.finetuned.filler_count_ratio` | Jumlah filler di app akan terlalu tinggi (> 1) atau rendah (< 1)? Untuk dilaporkan, bukan syarat gerbang |
| **U** | `val.finetuned.runaway_pct` | Apakah model mengulang-ulang kata? |

**Jangan memutuskan dari `wer` biasa.** `wer` memasukkan um/uh, jadi nilainya bisa membaik hanya karena filler mulai tertulis, walaupun kata lain memburuk. Pakai `lexical_wer`.

### 6.2 Gerbang 6: keputusan utama

Periksa dari atas. Pakai **baris pertama** yang cocok.

P `null` berarti model **tidak menulis filler sama sekali**. Itu bukan data yang tidak sah: lewati syarat P di #3, dan lanjutkan ke baris berikutnya.

| # | Kondisi | Putusan | Langkah berikutnya |
|---|---|---|---|
| 1 | R atau ΔL `null`, `fillers_in_reference` < 200, atau Gerbang 1 tidak lolos | **TIDAK SAH** | Perbaiki data atau proses, jalankan ulang. Jangan menilai model |
| 2 | U > 2, dan `val.baseline.runaway_pct` lebih rendah | **TIDAK STABIL** | P5 |
| 3 | P < 70 **atau** F > 1,0 | **MENGARANG FILLER** | P4 |
| 4 | ΔL `change` > 2 **dan** ΔL `low` > 0 | **MERUSAK KATA BIASA** | P5 |
| 5 | R ≥ 70 | **TERIMA** | Tahap F. Tidak perlu run tambahan |
| 6 | 40 ≤ R < 70 | **SEDANG** | [6.3](#63-kalau-putusannya-sedang-atau-lemah) |
| 7 | R < 40 **dan** ΔR `low` > 0 | **LEMAH, tapi belajar** | [6.3](#63-kalau-putusannya-sedang-atau-lemah) |
| 8 | R < 40 **dan** ΔR `low` ≤ 0 | **TIDAK BELAJAR** | Jangan coba setelan lain dulu. Curigai bug: lihat [6.4](#64-kalau-model-tidak-belajar-sama-sekali) |

**Asal batas-batas ini:**

| Batas | Asal |
|---|---|
| R 70 | Setara Whisper-**small** setelah fine-tuning di studi [WhisperD](https://arxiv.org/abs/2505.21551) (recall 72%). Untuk tiny, ini hasil yang sangat baik |
| R 40 | Mendekati Whisper-**tiny** setelah fine-tuning di studi yang sama (42%). Studi itu memakai rekaman pasien demensia dengan ±9 jam data training, jadi hanya patokan kasar |
| F 1,0 | Dari rumus skor app: 6 filler per menit membuat nilai filler menjadi 0, dengan bobot 20 dari 100. Jadi 1 filler karangan per menit memotong skor pengguna sekitar **3 poin** |
| P 70, ΔL 2, U 2 | **Pertimbangan praktis**, bukan dari studi. Boleh diubah tim, asal ditetapkan **sebelum** melihat hasil dan alasannya ditulis |

### 6.3 Kalau putusannya SEDANG atau LEMAH

Cari penyebabnya dulu. Pakai **baris pertama** yang cocok:

| # | Petunjuk | Penyebab yang paling mungkin | Perbaikan |
|---|---|---|---|
| 1 | Ra − R ≥ 15 | Model mendengar filler, tetapi tertukar antara "um" dan "uh" | **Bukan masalah besar untuk app**, karena totalnya tetap benar. Nilai ulang Gerbang 6 memakai **Ra** sebagai R, dan tulis alasannya di laporan |
| 2 | Gerbang 5 pola 1 (belum selesai belajar) | Training terlalu singkat | P1 |
| 3 | Gerbang 5 pola 3 (recall masih naik) | Checkpoint yang dipilih terlalu awal | P3 |
| 4 | Gerbang 5 pola 2 (overfitting) | Data kurang beragam | P2 |
| 5 | P ≥ 85 dan F < 0,5 | Model terlalu "hati-hati" menulis filler | P6 |
| 6 | Tidak ada yang cocok | Batas kemampuan model tiny | Baca `examples_val.missed_fillers` ([6.5](#65-membaca-contoh-kesalahan)), lalu P6 atau P7 |

**Berhenti mencoba** kalau salah satu terpenuhi:
- sudah 4 run, **atau**
- dua run berturut-turut menaikkan R kurang dari 5 poin dibanding run terbaik sebelumnya.

Setelah berhenti:
- Run terbaik berstatus SEDANG: pakai modelnya (Tahap F), dan tulis keterbatasannya di laporan. Detektor filler ([bagian 8](#8-rencana-cadangan)) opsional.
- Run terbaik berstatus LEMAH: pakai modelnya untuk memenuhi syarat fine-tuning, dan **aktifkan rencana cadangan** untuk penghitungan filler.

### 6.4 Kalau model TIDAK BELAJAR sama sekali

Recall yang tidak bergerak hampir selalu berarti ada kesalahan teknis. Periksa berurutan:

1. Label training: `data[data["split"] == "train"]["text"].head(20)`. Apakah "um/uh" ada di sana?
2. Model yang dievaluasi: apakah `FINAL_MODEL_DIR` berisi hasil run **ini**, bukan run lama?
3. `training.history`: apakah `eval_loss` turun? Kalau tidak, model memang tidak terlatih.
4. `hyp_ft` sama persis dengan `hyp_base` di semua contoh? Berarti model yang dimuat salah.
5. `steps_per_epoch` dan `train_utterances`: apakah jumlahnya masuk akal (ribuan utterance)?

Kalau kelimanya benar, barulah anggap sebagai LEMAH dan pakai 6.3.

### 6.5 Membaca contoh kesalahan

`examples_val` berisi tiga daftar. Untuk setiap contoh, bandingkan `text` (referensi), `hyp_base`, dan `hyp_ft`.

| Daftar | Yang dicari | Arti |
|---|---|---|
| `missed_fillers` | Filler hilang di awal kalimat | Potongan audio mungkin memotong awal bunyi |
| | Filler hilang di antara kata yang rapat ("and uh the") | Bunyinya sangat pendek. Sulit untuk model tiny |
| | Filler menjadi kata lain ("uh" → "a", "um" → "them") | Model mendengar bunyinya, tetapi salah menulis. Bisa membaik dengan data lebih banyak |
| `invented_fillers` | Referensi tidak punya "um", tetapi hasilnya punya | **Dengarkan audionya.** Kalau memang terdengar "um", referensinya yang kurang lengkap dan model sebenarnya benar |
| `word_errors` | Hasil berulang-ulang | Masalah stabilitas (P5) |
| | Nama orang, istilah teknis | Wajar. Bahan error analysis untuk laporan |
| | "5" vs "five", "okay" vs "ok" | Beda penulisan, bukan salah dengar |

Ambil **minimal 10 contoh** dan kelompokkan sebelum menyimpulkan. Satu atau dua contoh bukan pola.

### 6.6 Daftar perbaikan

Setiap perbaikan adalah **satu run baru**. Ubah hanya yang tertulis.

| Kode | Ubah di bagian 1.5 (kecuali disebut lain) | Untuk masalah | Risiko |
|---|---|---|---|
| **P1** | `MAX_STEPS = 5000` | Belum selesai belajar | Lebih lama; bisa overfitting |
| **P2** | `AMI_TRAIN_HOURS = 20.0`. Kalau sudah dicoba: `FREEZE_ENCODER = True` | Overfitting | Unduhan data baru; encoder beku bisa membatasi recall |
| **P3** | `MAX_STEPS` = step dengan recall terbaik di `history`, `load_best_model_at_end=False` di 10.3, dan hapus `EarlyStoppingCallback(...)` dari `callbacks` di 10.4. Model yang tersimpan adalah step terakhir, bukan `best_step` di laporan | Checkpoint terbaik untuk filler terlewat | WER bisa sedikit memburuk; periksa ΔL |
| **P4** | `AMI_FILLER_SHARE = 0.35` | Mengarang filler | Recall bisa turun |
| **P5** | `LEARNING_RATE = 5e-6`. Kalau sudah dicoba: `FREEZE_ENCODER = True` | Kata biasa memburuk, atau hasil tidak stabil | Belajar lebih lambat; recall bisa turun |
| **P6** | `AMI_FILLER_SHARE = 0.8` | Recall rendah, precision tinggi | Filler karangan bertambah; periksa P dan F |
| **P7** | Ganti model dasar ke `openai/whisper-tiny.en` | Recall atau WER mentok | Perlu ubah kode, lihat di bawah |

**Cara menjalankan run baru:**
1. Ganti nama folder run, misalnya `RUN_DIR = f"{DRIVE_ROOT}/runs/run2-p6"`. **Wajib**, karena kalau tidak, hasil run sebelumnya tertimpa.
2. *Runtime → Restart session*.
3. Jalankan semua bagian kecuali 8.4–8.9. `stock_models_val` di laporan run baru akan kosong, dan itu normal; pakai hasil run pertama.
4. **Jangan ubah** `AMI_EVAL_HOURS`, `SEED`, `MAX_MEETING_SHARE`, `AMI_DISTANT_TEST_HOURS`, atau `NOISE_TEST_SNR_DB` di antara run, dan biarkan folder `noise/` tetap kosong. Kalau berubah, data evaluasinya berbeda dan hasil antar run tidak bisa dibandingkan.

**Catatan P7 (`whisper-tiny.en`):** model ini khusus Inggris, sehingga mode bahasa Indonesia di app tidak akan berfungsi. Minta persetujuan tim dulu. Kode yang perlu diubah:
- 6.1: hapus `set_prefix_tokens(...)`;
- 6.2: hapus `language` dan `task` dari `model.generate`;
- 10.1: hapus pengaturan `language` dan `task` di `generation_config`;
- 12.3: `size="tiny.en"`; 12.5: `--model tiny.en`; 12.6–12.7: nama file berawalan `tiny.en-`;
- app membaca nama `tiny-*.onnx`, jadi ganti nama file sebelum diunggah.

**Jangan langsung naik ke `whisper-base` atau `whisper-small`.** Di studi WhisperD, `base` justru lebih rendah dari `tiny` (F1 0,46 vs 0,57). `small` lebih baik, tetapi app men-decode ulang kalimat kira-kira tiap detik, sehingga kemungkinan terlalu berat untuk HP.

### 6.7 Memilih run terbaik

1. Buang run dengan putusan #1–#4 di Gerbang 6.
2. Dari sisanya, pilih **R tertinggi** di `val`.
3. Kalau selisih R dua run **kurang dari 5 poin**, anggap setara. Pilih yang `val.finetuned.lexical_wer`-nya lebih rendah. Kalau masih setara, pilih konfigurasi yang lebih sederhana.
4. Kalau **semua** run terbuang, pilih yang pelanggarannya paling ringan, dan tulis terus terang di laporan bahwa modelnya tidak memenuhi kriteria.
5. Baru setelah memilih, buka blok `test` run itu untuk dilaporkan. **Jangan** mengganti pilihan karena angka `test` run lain lebih bagus.

### 6.8 Memeriksa hasil `test`

Ini bukan untuk memilih model, tetapi untuk mengetahui batas kemampuannya.

| Perbandingan | Arti |
|---|---|
| R `test.headset_mic` lebih rendah ≥ 10 poin dari R `val` | Hasil validasi terlalu optimistis. Laporkan angka `test` dan bahas penyebabnya |
| R `test.distant_mic` jauh di bawah `headset_mic` | Model lemah untuk mic jauh. Sarankan pengguna mendekatkan HP |
| WER naik bertahap: `clean` → `noise_20db` → `noise_10db` → `noise_5db` | Pola wajar. Laporkan tingkat pertama yang WER-nya naik ≥ 5 poin dari `clean` sebagai **batas kemampuan model** |
| `noise_20db` sudah jauh lebih buruk dari `clean` | Model sangat peka: noise ringan pun mengganggu. Laporkan sebagai keterbatasan, dan sarankan pengguna berlatih di tempat tenang |
| Hanya `noise_5db` yang memburuk | Model cukup tahan **white noise**. Jangan disimpulkan tahan terhadap kafe atau kelas ramai, karena itu tidak diuji |
| `I_ft` (insertion) atau filler karangan naik seiring noise | Model mengarang kata dari noise. Catat di error analysis |
| WER tidak berurutan (misalnya `noise_5db` lebih baik dari `noise_10db`) | Curigai kesalahan teknis atau sampel terlalu sedikit. Jangan menarik kesimpulan |
| `fast_1.25x` jauh lebih buruk dari `clean` | Model lemah untuk bicara cepat |

`test_conditions` hanya memakai 200 utterance per kondisi, jadi selisih kecil (kurang dari 5 poin recall) belum tentu bermakna. Bandingkan kondisi noise dan tempo dengan `clean`, bukan dengan `headset_mic`, karena hanya `clean` yang kalimatnya sama.

**Cara menyimpulkan hasil noise.** Model tidak dilatih dengan noise, jadi WER yang naik di kondisi noise **bukan** berarti fine-tuning gagal, dan bukan alasan untuk menambah run. Yang dibahas:
1. Mulai di tingkat SNR mana akurasi turun?
2. Apakah penurunan dari `clean` pada model fine-tuned lebih besar atau lebih kecil daripada baseline? Bandingkan (`WER_ft` noise − `WER_ft` clean) dengan (`WER_base` noise − `WER_base` clean).

Laporan harus menyebut bahwa noise-nya white noise dan model tidak dilatih dengan augmentasi noise. `config.noise_files_train` dan `config.noise_files_test` harus bernilai 0; kalau tidak, run itu memakai setelan berbeda dan tidak bisa dibandingkan dengan run lain.

### 6.9 Contoh analisis (angka FIKTIF)

> Angka berikut **karangan untuk contoh cara berpikir**. Jangan dikutip di laporan.

`R = 55, P = 88, F = 0,3, ΔL = +0,6 (−0,4 sampai 1,5), ΔR = +49 (43 sampai 55), Ra = 58, U = 0,2, best_step = 3000 = last_step = MAX_STEPS`

1. Gerbang 6 #1–#4: tidak ada yang cocok. Data cukup, stabil, tidak mengarang filler, dan ΔL melewati 0 sehingga kata biasa tidak terbukti memburuk.
2. #5 tidak terpenuhi (55 < 70). #6 cocok → **SEDANG**.
3. Tabel 6.3: Ra − R = 3, jadi bukan soal um/uh tertukar. Gerbang 5 pola 1 cocok → **P1**.
4. Keputusan: run 2 dengan `MAX_STEPS = 5000`, setelan lain tetap. P ≥ 85 juga mengarah ke P6, tetapi training yang belum selesai harus dibereskan lebih dulu.

---

## 7. Tahap F: Setelah model dipilih (bagian 12–13)

### F1. Export
Pastikan `RUN_DIR` menunjuk ke **run terpilih** dan `EXPORT_SOURCE = FINAL_MODEL_DIR`, lalu jalankan bagian 12 sampai 12.8. Bagian 12.7 memakai `hyp_ft`, jadi bagian 1–7, 8.1, dan 11.1 harus sudah dijalankan di sesi yang sama.

Notebook hanya mencetak WER untuk model int8. Tambahkan satu sel setelah 12.7 untuk melihat recall filler-nya:

```python
display(summarize(onnx_df, reference_column))
display(summarize(onnx_df, "hyp_onnx_int8"))
```

**Gerbang 7**

| Periksa | Lolos bila | Kalau tidak lolos |
|---|---|---|
| Selisih HF vs openai-whisper (12.4) | ≤ 1% | Jangan diunggah. Konversinya salah |
| WER int8 − WER HF | ≤ 2 poin | 2–5: boleh dipakai, laporkan selisihnya. > 5: jangan dipakai, periksa kuantisasi |
| `filler_recall` HF − int8 | ≤ 5 poin | Kuantisasi merusak deteksi filler. Pertimbangkan decoder tanpa kuantisasi (`tiny-decoder.onnx`, ±115 MB, bukan ±90 MB). Nama file di app harus disesuaikan |

### F2. Unggah
Ikuti bagian 13. Masukkan token HuggingFace **hanya** saat diminta; jangan ditulis di notebook. Repo model harus **publik**, karena app mengunduh tanpa login.

### F3. Serahkan ke tim app
Kirim:
- [ ] URL: `https://huggingface.co/<user>/<repo>/resolve/main`
- [ ] Yang perlu diganti: `_defaultBase` di `lib/core/speech/model_manager.dart`
- [ ] Peringatan: **hapus data app** di HP setelah mengganti URL. Kalau tidak, model lama tetap dipakai
- [ ] Keterbatasan: hanya di-fine-tune untuk bahasa Inggris; mode bahasa Indonesia bisa memburuk

### F4. Uji di HP
1. Rekam naskah pendek berbahasa Inggris dengan jumlah "um/uh" yang **sudah diketahui**, misalnya 10. Bandingkan dengan hitungan app. Ulangi dengan minimal 3 orang.
2. Ekspor benchmark latency dari layar hasil sesi, lalu jalankan `dart run tool/latency_stats.dart benchmark_*.json`.

**Gerbang 8**

| Hasil | Keputusan |
|---|---|
| Hitungan app dalam ±30% dari jumlah sebenarnya, dan P95 latency < 2 detik | Siap untuk user testing |
| Hitungan jauh **lebih rendah** daripada R di `val` | Suara presentasi berbeda dari data rapat AMI. Laporkan sebagai keterbatasan. Kalau masih ada jatah run, pertimbangkan menambah data presentasi |
| Hitungan jauh **lebih tinggi** | Lihat rinciannya di layar hasil. "like", "actually", "basically", dan "you know" juga dihitung walaupun dipakai sebagai kata biasa. Pisahkan dulu sebelum menyalahkan model |
| P95 ≥ 2 detik | Bandingkan dengan model asli di HP yang sama. Arsitekturnya sama, jadi kecepatannya seharusnya mirip. Kalau sama lambatnya, penyebabnya bukan fine-tuning |

Target 2 detik berasal dari `SPEC.md`. Batas ±30% adalah pertimbangan praktis.

### F5. Bahan untuk laporan

| Bahan | Sumber |
|---|---|
| Tabel baseline vs fine-tuned per kondisi | `baseline_vs_finetuned_test.csv`, `baseline_vs_finetuned_conditions.csv` |
| Alasan memilih model | `model_comparison.csv` |
| Kurva training | `training_curve.png` |
| Error analysis | `substitutions_*.csv`, `examples_val`, `per_utterance.csv` |
| Log eksperimen | [Tabel bagian 9](#9-log-eksperimen) |
| Latency | Hasil F4 |
| AI Usage Log | Catat: AI yang dipakai, untuk apa, dan **bagaimana hasilnya diverifikasi** |

---

## 8. Rencana cadangan

Dua jalur ini **belum ada kodenya** di repo. Jangan dikerjakan tanpa persetujuan tim.

| | Detektor filler terpisah | Pindah ke NeMo streaming |
|---|---|---|
| **Aktifkan bila** | Run terbaik LEMAH setelah jatah run habis | Gerbang 3 baris 1 terpenuhi, **dan** putusan Whisper terbaik SEDANG atau LEMAH |
| **Isi** | Model kecil yang mendengar audio dan menandai "um/uh", berjalan di samping Whisper | Fine-tune FastConformer streaming dengan NeMo, lalu export ke sherpa-onnx |
| **Yang dibutuhkan** | Data dengan waktu per kata (anotasi AMI asli atau PodcastFillers), model klasifikasi, integrasi app | Notebook baru, perubahan `LocalAsrEngine` dari model offline ke streaming |
| **Syarat dosen** | Tidak cukup sendirian, karena bukan ASR. Harus didampingi Whisper hasil fine-tune | Terpenuhi, kalau model ASR-nya di-fine-tune |
| **Perlu persetujuan** | Tim app | Tim app dan dosen |

Catatan teknis jalur NeMo:
- Pertahankan tokenizer bawaan. Ada laporan training gagal (WER tetap 1,0) yang diduga akibat tokenizer diganti.
- Pakai export **transducer**. Jalur CTC streaming NeMo di sherpa-onnx 1.13.8 salah menghitung fitur audio ([PR #4092](https://github.com/k2-fsa/sherpa-onnx/pull/4092)).
- Model keluarga ini pernah di-fine-tune di GPU 16 GB dengan batch 8 ([laporan](https://github.com/NVIDIA-NeMo/Speech/issues/10578)), jadi memori T4 kemungkinan cukup.

---

## 9. Log eksperimen

Salin tabel ini ke laporan. Isi dari `decision_report.json`, blok `val`.

| Run | Yang diubah | Alasan | best/last step | R | P | F | ΔL (low–high) | Putusan | Langkah berikutnya |
|---|---|---|---|---|---|---|---|---|---|
| 1 | – (default) | Run awal | 1500/2500 | 87,94 | 47,46 | 11,04 | -11,41 (-17,28 sampai -6,72) | MENGARANG FILLER | P4 |
| 2 | `AMI_FILLER_SHARE = 0.35` | P4 | 1500/2500 | 81,76 | 84,24 | 1,14 | -11,82 (-17,54 sampai -7,22) | MENGARANG FILLER (tipis) | P4 lagi |
| 3 | `AMI_FILLER_SHARE = 0.25` | P4 | 1250/2250 | 77,65 | 84,08 | 0,99 | -11,66 (-17,45 sampai -6,87) | TERIMA (tipis) | Tahap F |
| 4 | | | | | | | | | |

---

## 10. Kalau ada error

| Masalah | Solusi |
|---|---|
| `nvidia-smi: command not found` | Runtime belum T4 GPU |
| Error versi `numpy` atau `numba` setelah install | *Runtime → Restart session*, jalankan ulang dari 1.3 tanpa mengulang install |
| Pengambilan AMI berhenti di tengah | Jalankan ulang 2.3. Manifest baru ditulis di akhir, jadi split yang terputus diulang dari awal |
| `CUDA out of memory` | `BATCH_SIZE = 8`. Ini mengubah training, jadi catat di log |
| Sesi Colab terputus saat training | Jalankan ulang bagian 1–9 (8.4–8.9 boleh dilewati), lalu di 10.4 ganti `trainer.train()` menjadi `trainer.train(resume_from_checkpoint=True)`. **Belum diuji.** `val_history.csv` hanya akan berisi evaluasi setelah dilanjutkan, jadi Gerbang 5 kurang lengkap |
| Sesi terputus setelah training selesai | Model aman di Drive. Jalankan bagian 1–7, 8.1, 8.2, lalu langsung bagian 11 |
| Google Drive penuh | Hapus folder `checkpoint-*` milik run yang sudah selesai, lalu kosongkan Trash. Jangan hapus `final/` dan `results/` |
| Script export gagal | Pakai versi yang sama dengan app: `git clone --branch v1.13.8 --depth 1 https://github.com/k2-fsa/sherpa-onnx` |

Saat meminta bantuan, kirim: nomor bagian, pesan error **lengkap**, dan konfigurasi yang diubah.

---

## 11. Instruksi untuk AI

Kalau kamu AI yang diminta menganalisis hasil training ini, ikuti aturan berikut.

**Masukan yang dibutuhkan:** `decision_report.json`, file panduan ini, dan log eksperimen (bagian 9). Kalau salah satu tidak ada, minta dulu.

**Aturan**
1. Kerjakan gerbang **berurutan**: 1, 2, 3 (hanya run pertama), 5, lalu 6. Gerbang 4, 7, dan 8 dibaca dari hasil bagian 12 dan uji HP.
2. Di tabel yang bertuliskan "baris pertama yang cocok", periksa dari atas dan **berhenti** di baris pertama yang cocok. Tunjukkan angka untuk setiap baris yang diperiksa.
3. Kutip setiap angka bersama nama field-nya, misalnya `val.finetuned.filler_recall = …`. **Jangan** memperkirakan angka yang tidak ada. Kalau `null` atau hilang, tulis "tidak tersedia" dan jelaskan keputusan mana yang jadi tidak bisa diambil.
4. Keputusan hanya dari blok `val`. Jangan memakai `test` atau `test_conditions` untuk memilih run atau setelan.
5. Jangan menyebut perubahan sebagai "membaik" atau "memburuk" kalau rentang `low`–`high`-nya melewati 0. Sebut "belum meyakinkan".
6. Jangan memakai `wer` untuk menilai kata biasa. Pakai `lexical_wer`.
7. Usulkan **satu** perbaikan saja per run, dengan nilai konfigurasi persisnya.
8. Bedakan **fakta** (dari laporan), **dugaan** (interpretasimu), dan **patokan** (batas di panduan ini). Batas yang ditandai "pertimbangan praktis" bukan kebenaran ilmiah.
9. Kalau angka berada dalam 2 poin dari suatu batas, katakan bahwa putusannya tipis dan jelaskan apa yang terjadi kalau jatuh di sisi lain.
10. Kalau hasilnya tidak cocok dengan tabel mana pun, katakan begitu. Jangan memaksakan kategori.
11. Baca minimal 10 contoh di `examples_val` sebelum menyimpulkan penyebab. Kamu tidak bisa mendengar audionya, jadi minta pengguna mendengarkan contoh yang meragukan.

**Field di `decision_report.json`**

| Blok | Isi |
|---|---|
| `config` | Konfigurasi run ini |
| `data` | `audit` filler, `meetings` per split, `train_utterances`, `steps_per_epoch` |
| `stock_models_val` | Tabel 8.8. Kosong pada run kedua dan seterusnya |
| `training` | `best_step`, `last_step`, `history` (step, `eval_loss`, `val_wer`, `val_filler_recall`) |
| `val` | `baseline`, `finetuned`, dan `change` (masing-masing `change`, `low`, `high`) |
| `test` | Bentuk yang sama dengan `val`, per kondisi mikrofon |
| `test_conditions` | Baseline vs fine-tuned untuk clean, white noise 20/10/5 dB, cepat, lambat |
| `examples_val` | `missed_fillers`, `invented_fillers`, `word_errors` |

Semua nilai dalam persen atau poin persen, kecuali `filler_count_ratio` (rasio) dan `false_fillers_per_min` (per menit).

**Format jawaban**

```
1. Keabsahan data      : lolos/tidak, dengan angkanya
2. Kesehatan training  : pola Gerbang 5 nomor berapa, dengan angkanya
3. Putusan             : nama putusan Gerbang 6 + nomor baris, dengan angka tiap baris yang diperiksa
4. Penyebab            : dugaan + minimal 3 contoh dari examples_val
5. Langkah berikutnya  : satu tindakan (kode P atau Tahap F) + konfigurasi persisnya
6. Keyakinan           : tinggi/sedang/rendah + alasannya
7. Isian log           : satu baris siap tempel untuk tabel bagian 9
8. Yang belum diketahui: data yang tidak tersedia atau perlu didengarkan manusia
```

**Prompt siap salin**

```
Kamu membantu menganalisis hasil fine-tuning model ASR untuk project kuliah.
Saya lampirkan TRAINING_GUIDE.md, decision_report.json, dan log eksperimen.
Ikuti "Instruksi untuk AI" di bagian 11 panduan secara ketat: kerjakan gerbangnya
berurutan, kutip setiap angka dengan nama field-nya, ambil keputusan hanya dari
blok val, dan jangan mengarang angka. Jawab dengan format 8 poin di panduan.
Ini run ke-[ISI], dan yang saya ubah dari run sebelumnya: [ISI].
```
