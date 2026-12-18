# BINUS University — Final Project Submission Form & Guidelines

| Field | Details |
| :--- | :--- |
| **Academic Career** | Undergraduate / Master / Doctoral / Professional *) |
| **Term / Period** | Odd / Even / Compact *) \| Period (Only for Master): 1 / 2 *) |
| **Project Type** | ☐ Mid Project &nbsp;&nbsp; ☒ Final Project |
| **Academic Year** | 2026/2027 |
| **Code - Course** | COMP6822001 / Speech Recognition |
| **Faculty / Dept.** | School of Computer Science / Computer Science |
| **AI Use Type\*** | Integrated / Partial / Flexible / Limited / Independent \*\* |

> *\*) Strikethrough the unnecessary items*  
> *\*\*) Onsite Exam Type should be Independent*

---

## AI Use Types Reference

| AI Use Type | Descriptions | Sample Use |
| :--- | :--- | :--- |
| **Integrated** | AI use is part of the grading rubric and must be used according to the lecturer’s instructions. The type of AI, usage stages, and assessed aspects must be explicitly stated in the task description. Students may not use AI applications other than those required and must submit a declaration form. | AI-based final project, e.g., creating prompts, AI ethics evaluation, recommendation systems. |
| **Partial** | Students may use AI for up to 50% of the work process, including structure, idea development, or visualization. Usage must follow the course guidelines. Students must submit an AI use declaration form. | Video production, reflective vlog, exploratory essay, design work, final project. |
| **Flexible** | AI use in task creation is not regulated because it does not affect the assessed aspects of the task. If AI is used, students must submit a declaration. | Oral exams, venture pitching, class discussions, debates. |
| **Limited** | AI may only be used in the early stages (e.g., brainstorming or outlining) but not in final content writing or conclusions. Example: brainstorming topic ideas but not writing the final version. Students must submit an AI use declaration form. | Proposal writing, prototype-generating projects. |
| **Independent** | Students must complete the task without any AI assistance. All work must be entirely original. No declaration is required because AI use is strictly prohibited. Violations will be treated as academic integrity breaches. | Written exams. |

> **Important Notice:**  
> Please submit the project on time through Exam Apps according to the exam schedule.  
> **The penalty for CHEATING is DROP OUT!**

---

## Course Learning Outcomes (LO)

* **LO-1:** Explain the fundamental of speech recognition
* **LO-2:** Execute proper speech recognition experiments workflow
* **LO-3:** Analyze the strengths and weaknesses of a system that utilizes speech technology
* **LO-4:** Construct speech recognition system to solve real problems

---

# COMP6822001 — Speech Recognition
## FINAL PROJECT: Building a Real-Time Speech Recognition Application

### Deliverables
1. Working Real-Time Application
2. Technical Report

---

### 1. Project Description
Pada final project ini, mahasiswa diminta untuk merancang, membangun, menguji, dan mengevaluasi aplikasi Speech Recognition secara real-time untuk menyelesaikan suatu permasalahan nyata bagi target pengguna yang jelas.

Aplikasi harus menggunakan Speech Recognition model yang dijalankan secara **lokal**, tanpa menggunakan external Speech Recognition API.

Project harus menghasilkan sebuah aplikasi yang:
* menerima input suara secara real-time;
* memproses suara menggunakan local Speech Recognition model;
* menghasilkan transkripsi secara real-time;
* ditujukan kepada target user yang nyata dan teridentifikasi;
* telah diuji oleh target user;
* mendapatkan feedback dari target user; dan
* menggunakan hasil user testing dan feedback tersebut sebagai bagian dari evaluasi dalam Technical Report.

### 2. Learning Outcomes
Final project ini mengukur:
* **LO-1:** Explain the fundamental of speech recognition.
* **LO-2:** Execute proper speech recognition experiments workflow.
* **LO-3:** Analyze the strengths and weaknesses of a system that utilizes speech technology.
* **LO-4:** Construct speech recognition system to solve real problems.

### 3. Definition of Real-Time Speech Recognition
Dalam project ini, real-time speech recognition didefinisikan sebagai:
> *"A speech recognition system that processes incoming speech continuously while the user is speaking and produces partial or updated transcription with low latency, without requiring the user to finish recording and upload the complete audio before transcription begins."*

Dengan demikian, aplikasi **tidak dianggap real-time** apabila workflow-nya:
```text
Speak
  ↓
Stop Recording
  ↓
Upload/Process Complete Audio
  ↓
Wait
  ↓
Transcript
```

Sebaliknya, aplikasi yang memenuhi requirement real-time harus memiliki workflow seperti:
```text
User starts speaking
        ↓
Audio stream captured
        ↓
Continuous processing
        ↓
Partial transcription
        ↓
Updated transcription
        ↓
User continues speaking
```

**Contoh:**
* **User:** *"Good morning everyone, today we..."*
* **Application:** *"Good morning..."*
* **User:** *"...will discuss speech recognition."*
* **Application:** *"Good morning everyone, today we will discuss speech recognition."*

Transcription harus mulai muncul ketika speech sedang berlangsung, bukan hanya setelah seluruh rekaman selesai.

#### Operational Requirement
Untuk keperluan project ini, sistem minimal harus:
* menerima audio secara continuous/streaming;
* melakukan inference selama speech berlangsung;
* menghasilkan partial/intermediate transcription;
* memperbarui transcription ketika speech berikutnya diterima;
* tidak membutuhkan complete audio recording sebelum proses transcription dimulai.

Mahasiswa juga harus menjelaskan latency atau responsiveness sistem dalam laporan.

### 4. Real-World Problem Requirement
Project harus menyelesaikan permasalahan nyata, bukan sekadar membuat demo Speech-to-Text. Mahasiswa harus dapat menjawab:
> *"Who will use this application, what problem do they have, and how does the application help them?"*

Project proposal harus menjelaskan:
* **Target User:** Siapa pengguna aplikasi? *(Contoh: university lecturers, students, journalists, customer service agents, meeting participants, content creators, people who need accessibility support, field workers, administrative staff.)*
* **User Problem:** Apa masalah yang dialami target user?
* **Proposed Solution:** Bagaimana aplikasi Speech Recognition membantu menyelesaikan masalah tersebut?
* **Usage Scenario:** Dalam kondisi apa aplikasi akan digunakan?

### 5. Target User Must Be Real
Target user tidak boleh hanya berupa asumsi.
* **Contoh yang tidak cukup:** *“Our target users are students.”*
* **Contoh yang lebih konkret:** *“The target users are university students who need real-time lecture transcription to help them review spoken explanations during class.”*

Lebih baik lagi apabila mahasiswa dapat mengidentifikasi kelompok pengguna yang benar-benar dapat ditemui dan diuji. Target user harus relevan dengan problem yang dipilih.

### 6. User Testing Requirement
Setiap project wajib melakukan user testing terhadap target user yang telah ditentukan. User testing dilakukan setelah aplikasi mencapai kondisi yang dapat digunakan.

Tujuan user testing adalah untuk mengetahui:
* apakah aplikasi benar-benar membantu user;
* apakah aplikasi mudah digunakan;
* apakah transcription cukup responsive;
* apakah output dapat dipahami;
* apa masalah yang dialami user; dan
* apa improvement yang dibutuhkan.

#### Minimum User Testing
Mahasiswa harus melakukan testing terhadap **minimal 5 target users**. Apabila project memiliki target user yang sangat spesifik dan sulit direkrut, jumlah tersebut dapat disesuaikan berdasarkan persetujuan dosen. User yang diuji harus sesuai dengan target user yang ditentukan dalam project.

### 7. User Testing Procedure
User testing minimal harus mencakup:
1. **Task:** Berikan user beberapa task yang realistis.  
   *(Contoh: “Use the application to transcribe a short lecture explanation.” atau “Use the application during a simulated meeting and review the resulting transcription.”)*
2. **Observation:** Catat bagaimana user menggunakan aplikasi.
3. **User Feedback:** Kumpulkan feedback dari user melalui questionnaire, interview, rating scale, short survey, atau structured feedback form.
4. **Analysis:** Analisis feedback dan identifikasi usability problems, recognition problems, latency problems, confusing interaction, useful features, missing features, dan overall user satisfaction.

### 8. User Testing Data
Laporan harus menyertakan hasil user testing.

**Contoh:**

| User | Ease of Use | Responsiveness | Transcription Quality | Overall Satisfaction |
| :--- | :---: | :---: | :---: | :---: |
| U1 | 4/5 | 4/5 | 4/5 | 4/5 |
| U2 | 5/5 | 4/5 | 4/5 | 5/5 |
| U3 | 4/5 | 3/5 | 4/5 | 4/5 |
| U4 | 4/5 | 4/5 | 3/5 | 4/5 |
| U5 | 5/5 | 5/5 | 4/5 | 5/5 |

Kemudian berikan analisis:
> *Most users considered the application easy to use. However, three users reported that transcription updates became noticeably slower when speaking continuously for a long period.*

### 9. User Review Must Be Included in the Report
User feedback tidak boleh hanya dikumpulkan tetapi tidak digunakan. Mahasiswa harus menghubungkan feedback dengan evaluasi sistem.

**Contoh:**
* **User feedback:** Users reported that technical terms were frequently transcribed incorrectly.
* **System evaluation:** WER analysis also shows a higher error rate for domain-specific terminology.
* **Interpretation:** The quantitative evaluation and user feedback indicate that domain-specific vocabulary is one of the major weaknesses of the current system.

Dengan demikian:
```text
System Testing + User Testing
              ↓
     Combined Evaluation
              ↓
   Strengths & Weaknesses
              ↓
Improvement Recommendations
```

### 10. Application Requirements
Aplikasi minimal harus memiliki:
* **Input:** Continuous microphone/audio stream.
* **Processing:** Audio streaming, preprocessing, local Speech Recognition inference, partial transcription.
* **Output:** Real-time transcription displayed to the user.

**Contoh Interface:**
```text
┌──────────────────────────────────────────┐
│       REAL-TIME SPEECH RECOGNITION       │
├──────────────────────────────────────────┤
│                                          │
│             ● Recording                  │
│                                          │
│  "Good morning everyone, today we will   │
│   discuss speech recognition..."         │
│                                          │
│                                          │
│  Latency: 0.8 s                          │
│  Status: Listening                       │
│                                          │
│           [ Stop ]                       │
└──────────────────────────────────────────┘
```

### 11. External API Restriction
**External Speech Recognition API is NOT allowed.** Tidak diperbolehkan menggunakan external service untuk melakukan Speech Recognition inference.

* **Tidak Diperbolehkan:** Google Speech-to-Text API, Microsoft Azure Speech, Amazon Transcribe, OpenAI Speech API, AssemblyAI, dan layanan Speech Recognition external lainnya. Speech Recognition harus dijalankan secara lokal.
* **Diperbolehkan:** Pretrained ASR models, open-source ASR models, Hugging Face models, PyTorch, TensorFlow, ONNX, torchaudio, librosa, FFmpeg, dan framework/library pendukung.

### 12. Experimental Evaluation
Selain user testing, mahasiswa wajib melakukan technical evaluation terhadap sistem. Minimal terdapat:
* **Baseline:** Kondisi normal sistem.
* **Experimental Condition:** Minimal satu kondisi yang memengaruhi Speech Recognition.

**Contoh:**

| Experiment | Condition |
| :--- | :--- |
| **Baseline** | Clean speech |
| **E1** | Background noise |
| **E2** | Different speakers |
| **E3** | Different speaking speed |
| **E4** | Different microphone |
| **E5** | Different accent |
| **E6** | Different audio quality |

Pilih eksperimen yang paling relevan dengan masalah aplikasi.

### 13. Quantitative Evaluation
Minimal gunakan **Word Error Rate (WER)**:
$$\text{WER} = \frac{S + D + I}{N}$$

Mahasiswa juga harus mengukur aspek real-time yang relevan, misalnya:
* transcription latency;
* response time;
* processing delay;
* real-time factor;
* throughput.

Tidak semua metric harus digunakan. Pilih metric yang sesuai dengan sistem. Yang penting, mahasiswa dapat menjawab:
1. *How accurate is the system?*
2. *How responsive is the system?*

### 14. Error Analysis
Analisis minimal harus mencakup beberapa contoh kesalahan transcription:

| Reference | System Output | Error Type |
| :--- | :--- | :--- |
| speech recognition | speech recognition | Correct |
| machine learning | machine learning | Correct |
| artificial intelligence | artificial intelligent | Substitution |
| natural language processing | natural processing | Deletion |

Identifikasi pola error, misalnya: technical terms, proper nouns, accents, noisy speech, fast speech, overlapping speech, pronunciation, atau low-quality audio.

### 15. Technical Report Structure
Gunakan struktur berikut:
1. **Introduction:** Background, Real-world problem, Target user, User problem, Problem statement, Project objectives, Project scope
2. **Speech Recognition Fundamentals:** Speech Recognition concepts, Speech processing, Speech Recognition pipeline, Selected model, Model architecture, Local inference, Relevant algorithms, Model limitations
3. **System Design:** System architecture, Data flow, Audio streaming, Preprocessing, Local ASR model, Inference pipeline, Real-time transcription, Application interface
4. **Implementation:** Development environment, Hardware, Software, Frameworks/libraries, Model, Application implementation, Technical decisions
5. **Technical Experiment:** Dataset/audio samples, Experimental design, Baseline, Experimental conditions, Evaluation metrics, Results, WER/CER, Latency/responsiveness, Error analysis
6. **User Testing:** Target users, Number of users, User characteristics relevant to the application, Testing scenario, Tasks, Testing procedure, Questionnaire/interview method, User feedback, User evaluation results
7. **Discussion:** Gabungkan hasil technical evaluation dan user testing. Bahas: System strengths, System weaknesses, Recognition errors, Latency, Usability, User satisfaction, Problems identified by users, Limitations, Potential improvements
8. **Conclusion:** Main findings, Achievement of project objectives, System performance, User testing findings, Main limitations, Future improvements

### 16. Required Evidence
Technical Report harus memberikan bukti bahwa project benar-benar dilakukan. Minimal sertakan:
* screenshot aplikasi;
* system architecture diagram;
* experimental results;
* transcription examples;
* WER/evaluation results;
* latency measurement;
* user testing results;
* user feedback;
* analysis of feedback.

### 17. Deliverables
Hanya terdapat dua deliverables utama:
1. **Working Real-Time Application:** Dapat dijalankan, menerima speech secara real-time, melakukan local inference, menghasilkan partial/updated transcription, memiliki target user yang jelas, dan menyelesaikan real-world problem.
2. **Technical Report:** Mencakup fundamental, system design, implementation, technical experiments, quantitative evaluation, error analysis, user testing, user feedback, strengths and weaknesses, dan conclusion.

### 18. Assessment Rubric
**Total: 100 points**

| Component | Weight | LO |
| :--- | :---: | :---: |
| Speech Recognition Fundamentals | 15% | LO-1 |
| Experimental Workflow & Technical Evaluation | 20% | LO-2 |
| System Analysis & User Evaluation | 20% | LO-3 |
| Real-Time Speech Recognition Application | 30% | LO-4 |
| Real-World Problem & Target User | 5% | LO-4 |
| AI Usage, Verification & Reflection | 10% | LO-1, LO-2, LO-3, LO-4 |
| **Total** | **100%** | |

#### Performance Criteria

| Criterion | Excellent (90–100) | Good (80–89) | Satisfactory (70–79) | Limited (60–69) | Poor (<60) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Fundamentals** | Explains Speech Recognition concepts accurately and connects them deeply to the implemented system | Accurate explanation with minor gaps | Basic understanding with limited depth | Incomplete or several conceptual errors | Unable to explain core concepts |
| **Experimentation** | Rigorous, systematic, reproducible experiments with appropriate metrics | Systematic experiments with minor limitations | Functional but limited experimental design | Incomplete or weakly justified | No meaningful experiment |
| **System Analysis & User Evaluation** | Combines technical results and user feedback to provide rigorous analysis of strengths, weaknesses, and limitations | Strong analysis with minor gaps | Basic analysis with limited interpretation | Mostly descriptive | Little/no meaningful analysis |
| **Real-Time Application** | Fully functional real-time local ASR application with strong responsiveness and reliable transcription | Functional real-time system with minor limitations | Functional but limited in robustness or responsiveness | Partially real-time or unstable | No functional real-time application |
| **Real-World Problem & Target User** | Clearly defined real problem, well-identified target users, and strong evidence of user relevance | Clear problem and target users with reasonable validation | Problem is relevant but user validation is limited | Weak connection between system and user | No clear real-world problem/user |

### 19. Project Success Criteria
Sebuah project dianggap memenuhi final project apabila:
* [x] memiliki real-world problem
* [x] memiliki target user yang nyata
* [x] membangun aplikasi Speech Recognition
* [x] bekerja secara real-time
* [x] menggunakan local Speech Recognition inference
* [x] tidak menggunakan external Speech Recognition API
* [x] melakukan technical evaluation
* [x] melakukan user testing
* [x] menggunakan target user yang relevan
* [x] mengumpulkan user feedback
* [x] memasukkan hasil user testing ke dalam report
* [x] menganalisis strengths dan weaknesses sistem

### 20. Final Project Philosophy
Final project ini bukan sekadar membuat aplikasi Speech-to-Text. Project yang baik harus menunjukkan:
> *"A real user has a real problem, and you built a real-time speech recognition system to address that problem, tested it technically, tested it with real users, and critically evaluated its strengths and limitations."*

Alur keseluruhan project:
```text
REAL PROBLEM
     ↓
REAL TARGET USER
     ↓
SYSTEM DESIGN
     ↓
REAL-TIME ASR APPLICATION
     ↓
TECHNICAL TESTING
     ↓
USER TESTING
     ↓
USER FEEDBACK
     ↓
SYSTEM ANALYSIS
     ↓
CONCLUSION & IMPROVEMENT
```
*The goal is not simply to make Speech Recognition work. The goal is to understand whether it works, for whom it works, under what conditions it fails, and whether it actually solves a real problem.*

---

### 21. Use of AI in the Project
AI tools are allowed and encouraged in the development of this project (brainstorming, problem definition, literature exploration, system design, programming, debugging, documentation, testing, data analysis, writing/editing, UI development).

Namun, mahasiswa tetap bertanggung jawab penuh terhadap correctness aplikasi, architecture dan implementation, experimental design, evaluation, analysis, interpretation, dan seluruh isi laporan.

#### 21.1 AI Use Must Be Transparent
Setiap penggunaan AI yang material terhadap project harus didokumentasikan (AI tool, tujuan, bagian yang dibantu, penggunaan output, verifikasi output, dan keputusan mahasiswa).

| AI Tool | Purpose | Used For | Verification |
| :--- | :--- | :--- | :--- |
| LLM | Coding assistance | Audio streaming module | Tested using multiple audio inputs |
| AI coding assistant | Debugging | Real-time inference issue | Verified through latency testing |
| LLM | Documentation | Initial report draft | Rewritten and verified by student |
| LLM | Data analysis assistance | WER interpretation | Cross-checked with experimental results |

#### 21.2 AI Usage Log
Setiap project wajib menyertakan **AI Usage Log** di dalam Technical Report:

| No. | AI Tool | Purpose | Prompt/Instruction Summary | Output Used | Student Verification |
| :---: | :--- | :--- | :--- | :--- | :--- |
| 1 | LLM | Generate initial architecture | Asked for possible ASR architecture | Partially used | Architecture tested and modified |
| 2 | Coding AI | Debug streaming code | Asked to identify audio buffer issue | Used | Tested with live microphone |
| 3 | LLM | Analyze errors | Asked to categorize transcription errors | Used as initial analysis | Compared with actual results |

#### 21.3 AI Does Not Replace Understanding
Mahasiswa harus mampu menjelaskan bagian penting dari project pada saat evaluation/demo (cara kerja model, alasan pemilihan model, audio streaming, real-time inference, pengukuran latency, perhitungan WER, analisis hasil eksperimen, architectural decisions, dan kode yang dihasilkan AI).

#### 21.4 AI Verification
Output AI tidak boleh langsung dianggap benar dan harus diverifikasi secara empiris atau teknis:
```text
AI Suggestion → Student Evaluation → Implementation → Testing → Verification → Final Decision
```

#### 21.5 AI Assessment
**AI Usage & Critical Evaluation: 10%**

| Criterion | Excellent (90–100) | Good (80–89) | Satisfactory (70–79) | Limited (60–69) | Poor (<60) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **AI Usage & Transparency** | AI digunakan secara efektif, transparan, terdokumentasi, dan output diverifikasi secara sistematis | AI usage documented and generally well verified | AI usage documented but verification is limited | Limited documentation or unclear AI contribution | AI usage is hidden, undocumented, or cannot be explained |
| **Critical Use of AI** | Student critically evaluates AI output, identifies errors/limitations, and makes informed decisions | Student evaluates AI output with minor gaps | Student primarily accepts AI suggestions with limited evaluation | Little evidence of critical evaluation | Student cannot explain or evaluate AI-generated work |

#### 21.6 AI and Academic Integrity
Hal-hal berikut **tidak diperbolehkan** (termasuk pelanggaran akademik serius):
* mengklaim pekerjaan AI sebagai hasil pemikiran sendiri tanpa disclosure;
* menggunakan AI untuk menghasilkan hasil eksperimen yang tidak pernah dilakukan;
* membuat atau memalsukan user testing / data pengguna fiktif;
* membuat hasil WER atau evaluation metrics fiktif;
* membuat klaim performa sistem tanpa evidence.

#### 21.7 AI and User Testing
AI dapat membantu menyusun questionnaire, interview questions, dan menganalisis qualitative feedback, namun **tidak boleh menggantikan real users**. Jika membutuhkan 5 users, mahasiswa harus benar-benar menguji 5 real target users.

#### 21.8 AI Declaration
Pada bagian akhir Technical Report, mahasiswa wajib menyertakan deklarasi berikut:

* **Jika menggunakan AI:**
  > **AI Usage Declaration**  
  > I acknowledge that AI tools were used during the development of this project. I have disclosed the relevant AI tools and their purposes in the AI Usage Log. I remain responsible for the correctness of the application, experimental results, analysis, user testing, and conclusions presented in this report.

* **Jika tidak menggunakan AI:**
  > **AI Usage Declaration**  
  > No generative AI or AI-assisted development tools were used substantially in the development of this project.

#### 21.9 Principle of AI Use
> *"AI may assist your work, but AI cannot replace your understanding, experimentation, or responsibility."*

Penilaian berfokus pada **how effectively, critically, transparently, and responsibly you use AI**.