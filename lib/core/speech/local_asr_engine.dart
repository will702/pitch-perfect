import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../audio/audio_chunk.dart';
import 'model_manager.dart';
import 'speech_recognition_engine.dart';
import 'speech_recognition_result.dart';

/// On-device Whisper via sherpa-onnx, running in a dedicated isolate.
/// Whisper is an offline model, so partials are produced by re-decoding the
/// current utterance buffer about every second; an utterance is finalized
/// after ~700 ms of trailing silence or when the buffer reaches 20 s.
class LocalAsrEngine implements SpeechRecognitionEngine {
  LocalAsrEngine({this.language = 'en', ModelManager? models}) : _models = models ?? ModelManager();

  final String language;
  final ModelManager _models;
  final _progress = StreamController<double>.broadcast();

  bool _disposed = false;
  final _ready = Completer<void>();
  final _released = Completer<void>();
  Isolate? _isolate;
  ReceivePort? _rx;
  SendPort? _tx;
  StreamController<SpeechRecognitionResult>? _out;
  StreamSubscription<AudioChunk>? _sub;

  @override
  Stream<double> get initProgress => _progress.stream;

  @override
  Future<void> initialize() async {
    final paths = await _models.ensure(_progress.add);
    if (_disposed || _ready.isCompleted) return;
    final rx = ReceivePort();
    _rx = rx;
    final ready = _ready;
    rx.listen((m) {
      if (m is SendPort) {
        _tx = m;
        m.send(['init', paths.encoder, paths.decoder, paths.tokens, language]);
      } else if (m == 'ready') {
        if (!ready.isCompleted) ready.complete();
      } else if (m == 'disposed') {
        if (!_released.isCompleted) _released.complete();
      } else if (m is String && m.startsWith('error:')) {
        final e = StateError(m.substring(6));
        if (!ready.isCompleted) {
          ready.completeError(e);
        } else {
          _out?.addError(e);
        }
      } else if (m == 'done') {
        _out?.close();
      } else if (m is List) {
        _out?.add(
          SpeechRecognitionResult(
            text: m[0] as String,
            start: Duration(microseconds: m[1] as int),
            end: Duration(microseconds: m[2] as int),
            isFinal: m[3] as bool,
            inferenceStartedAt: DateTime.fromMicrosecondsSinceEpoch(m[4] as int),
            resultReceivedAt: DateTime.now(),
          ),
        );
      }
    });
    _isolate = await Isolate.spawn(_entry, rx.sendPort);
    if (_disposed) {
      _isolate?.kill(priority: Isolate.immediate);
      return;
    }
    await ready.future.timeout(const Duration(seconds: 60));
  }

  @override
  Stream<SpeechRecognitionResult> recognize(Stream<AudioChunk> audio) {
    final out = StreamController<SpeechRecognitionResult>();
    _out = out;
    _sub = audio.listen(
      (c) => _tx?.send([
        'audio',
        c.timestamp.inMicroseconds,
        TransferableTypedData.fromList([c.samples]),
      ]),
      onError: out.addError,
      onDone: () => _tx?.send(['flush']),
    );
    return out.stream;
  }

  @override
  Future<void> reset() async => _tx?.send(['reset']);

  void cancelInitialization() {
    _models.cancel();
    if (!_ready.isCompleted) _ready.complete();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    cancelInitialization();
    await _sub?.cancel();
    _sub = null;
    if (_tx != null) {
      _tx!.send(['dispose']);
      try {
        await _released.future.timeout(const Duration(seconds: 2));
      } on TimeoutException {
        // A stalled worker must not prevent shutdown.
      }
    }
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _rx?.close();
    _rx = null;
    _tx = null;
    final out = _out;
    _out = null;
    if (out != null && !out.isClosed) await out.close();
    await _progress.close();
  }

  // ---- isolate side ----

  static void _entry(SendPort reply) {
    final port = ReceivePort();
    reply.send(port.sendPort);
    UtteranceBuffer? w;
    sherpa.OfflineRecognizer? recognizer;
    port.listen((m) {
      final l = m as List;
      try {
        switch (l[0]) {
          case 'init':
            sherpa.initBindings();
            recognizer = _recognizer(l[1], l[2], l[3], l[4]);
            w = UtteranceBuffer(reply, (samples) {
              final rec = recognizer!;
              final stream = rec.createStream();
              try {
                stream.acceptWaveform(samples: samples, sampleRate: 16000);
                rec.decode(stream);
                return rec.getResult(stream).text.trim();
              } finally {
                stream.free();
              }
            });
            reply.send('ready');
          case 'audio':
            w?.add((l[2] as TransferableTypedData).materialize().asFloat32List(), l[1] as int);
          case 'flush':
            try {
              w?.finalizeUtterance();
            } catch (e) {
              reply.send('error:$e');
            }
            reply.send('done');
          case 'reset':
            w?.clear();
          case 'dispose':
            w?.clear();
            try {
              recognizer?.free();
            } finally {
              port.close();
              reply.send('disposed');
            }
        }
      } catch (e) {
        reply.send('error:$e');
      }
    });
  }
}

sherpa.OfflineRecognizer _recognizer(String encoder, String decoder, String tokens, String lang) =>
    sherpa.OfflineRecognizer(
      sherpa.OfflineRecognizerConfig(
        model: sherpa.OfflineModelConfig(
          whisper: sherpa.OfflineWhisperModelConfig(
            encoder: encoder,
            decoder: decoder,
            language: lang,
            task: 'transcribe',
          ),
          tokens: tokens,
          numThreads: 2,
          debug: false,
        ),
      ),
    );

/// Accepts 16 kHz mono samples and decodes at most one pending partial.
class UtteranceBuffer {
  UtteranceBuffer(this._reply, this._recognize);
  final String Function(Float32List) _recognize;
  Timer? _pending;
  static const _sr = 16000;
  static const _maxSamples = 20 * _sr;
  static const _prerollSamples = _sr * 3 ~/ 10;
  static const _silenceToFinal = Duration(milliseconds: 700);
  static const _partialEvery = Duration(seconds: 1);
  static const _voiceRms = 0.012;

  final SendPort _reply;

  final Float32List _buf = Float32List(_maxSamples);
  int _len = 0;
  int _startMicros = 0;
  int _voicedSamples = 0;
  int _trailingSilence = 0;
  int _sinceDecode = 0;
  int _decodeBackoff = 0; // samples to wait, grows when decode is slow
  String _lastPartial = '';

  void clear() {
    _pending?.cancel();
    _pending = null;
    _len = 0;
    _voicedSamples = 0;
    _trailingSilence = 0;
    _sinceDecode = 0;
    _lastPartial = '';
    _decodeBackoff = 0;
  }

  void add(Float32List s, int tsMicros) {
    // Capture callbacks need not line up with VAD frames or utterance boundaries.
    for (var i = 0; i < s.length;) {
      final end = min<int>(s.length, i + min<int>(_sr ~/ 50, _maxSamples - _len));
      _frame(Float32List.sublistView(s, i, end), tsMicros + i * 1000000 ~/ _sr);
      i = end;
    }
  }

  void _frame(Float32List s, int tsMicros) {
    var e = 0.0;
    for (final x in s) {
      e += x * x;
    }
    final voiced = sqrt(e / s.length) > _voiceRms;

    if (_voicedSamples == 0 && !voiced) {
      // Idle: keep only a short pre-roll so the first phoneme isn't clipped.
      _append(s, tsMicros, isIdle: true);
      return;
    }
    _append(s, tsMicros);
    if (voiced) {
      _voicedSamples += s.length;
      _trailingSilence = 0;
    } else {
      _trailingSilence += s.length;
    }
    _sinceDecode += s.length;

    final silenceDone = _trailingSilence * 1000000 ~/ _sr >= _silenceToFinal.inMicroseconds;
    if (_len >= _maxSamples || silenceDone) {
      finalizeUtterance();
    } else if (_voicedSamples >= _sr ~/ 4 &&
        _sinceDecode >= _partialEvery.inMicroseconds * _sr ~/ 1000000 + _decodeBackoff) {
      // Let queued chunks extend the partial before running expensive inference.
      _pending ??= Timer(Duration.zero, () {
        _pending = null;
        try {
          _decode(isFinal: false);
        } catch (e) {
          _reply.send('error:$e');
        }
      });
    }
  }

  void _append(Float32List s, int tsMicros, {bool isIdle = false}) {
    if (_len == 0) _startMicros = tsMicros;
    _buf.setRange(_len, _len + s.length, s);
    _len += s.length;
    if (isIdle && _len > _prerollSamples) {
      final keep = _prerollSamples;
      _buf.setRange(0, keep, _buf, _len - keep);
      _startMicros = tsMicros + s.length * 1000000 ~/ _sr - keep * 1000000 ~/ _sr;
      _len = keep;
    }
  }

  void finalizeUtterance() {
    try {
      if (_voicedSamples >= _sr ~/ 5 && _len > 0) _decode(isFinal: true);
    } finally {
      clear();
    }
  }

  void _decode({required bool isFinal}) {
    final t0 = DateTime.now();
    var text = _recognize(Float32List.sublistView(_buf, 0, _len));
    _sinceDecode = 0;
    final took = DateTime.now().difference(t0);
    // If decoding is slower than real time, wait proportionally longer.
    _decodeBackoff = max(
      0,
      (took.inMicroseconds * 2 * _sr ~/ 1000000) - _partialEvery.inSeconds * _sr,
    );
    if (isFinal && text.isEmpty) text = _lastPartial;
    if (text.isEmpty || (!isFinal && text == _lastPartial)) return;
    _lastPartial = text;
    _reply.send([
      text,
      _startMicros,
      _startMicros + _len * 1000000 ~/ _sr,
      isFinal,
      t0.microsecondsSinceEpoch,
    ]);
  }
}
