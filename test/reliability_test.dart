import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pitch_perfect/core/analysis/audio_analysis_engine.dart';
import 'package:pitch_perfect/core/audio/audio_chunk.dart';
import 'package:pitch_perfect/core/benchmark/latency_recorder.dart';
import 'package:pitch_perfect/core/benchmark/wer.dart';
import 'package:pitch_perfect/core/speech/local_asr_engine.dart';
import 'package:pitch_perfect/core/speech/model_manager.dart';
import 'package:pitch_perfect/core/speech/speech_recognition_result.dart';

void main() {
  test('truncated model download is rejected and partial file is removed', () async {
    final dir = await Directory.systemTemp.createTemp('pp-test');
    addTearDown(() => dir.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((r) {
      r.response.write('truncated');
      r.response.close();
    });
    final models = ModelManager(dirOverride: dir, baseUrl: 'http://127.0.0.1:${server.port}');
    await expectLater(models.ensure((_) {}), throwsFormatException);
    expect(await models.locate(), isNull);
    expect(await dir.list().isEmpty, isTrue);
  });

  test('boundary preserves voiced tail and silence finalizes it', () async {
    final rx = ReceivePort();
    addTearDown(rx.close);
    final events = <List>[];
    rx.listen((e) => events.add(e as List));
    final b = UtteranceBuffer(rx.sendPort, (s) => s.length.toString());
    b.add(Float32List(328000)..fillRange(0, 328000, .1), 0);
    b.add(Float32List(11200), 20500000);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(events.map((m) => m.sublist(0, 4)).toList(), [
      ['320000', 0, 20000000, true],
      ['19200', 20000000, 21200000, true],
    ]);
  });

  test('partial work is coalesced and flush supersedes a pending partial', () async {
    final rx = ReceivePort();
    addTearDown(rx.close);
    final lengths = <int>[];
    final b = UtteranceBuffer(rx.sendPort, (s) {
      lengths.add(s.length);
      return 'words';
    });
    final second = Float32List(16000)..fillRange(0, 16000, .1);
    b.add(second, 0);
    b.add(second, 1000000);
    await Future<void>.delayed(Duration.zero);
    b.add(second, 2000000);
    b.finalizeUtterance();
    await Future<void>.delayed(Duration.zero);
    expect(lengths, [32000, 48000]);
  });

  test('empty final falls back to the last partial only for the same utterance', () async {
    final rx = ReceivePort();
    addTearDown(rx.close);
    final events = StreamIterator(rx);
    addTearDown(events.cancel);
    var response = 'last words';
    final buffer = UtteranceBuffer(rx.sendPort, (_) => response);
    final voice = Float32List(16000)..fillRange(0, 16000, .1);
    buffer.add(voice, 0);
    expect(await events.moveNext(), isTrue);
    expect(events.current[3], isFalse);
    response = '';
    buffer.finalizeUtterance();
    expect(await events.moveNext(), isTrue);
    expect(events.current.sublist(0, 4), ['last words', 0, 1000000, true]);

    buffer.add(voice, 1000000);
    buffer.finalizeUtterance();
    rx.sendPort.send('end');
    expect(await events.moveNext(), isTrue);
    expect(events.current, 'end');
  });

  test('failed final decode clears pending partial and resets the buffer', () async {
    final rx = ReceivePort();
    addTearDown(rx.close);
    var calls = 0;
    final buffer = UtteranceBuffer(rx.sendPort, (_) {
      calls++;
      throw StateError('decode failed');
    });
    buffer.add(Float32List(16000)..fillRange(0, 16000, .1), 0);
    expect(buffer.finalizeUtterance, throwsStateError);
    await Future<void>.delayed(Duration.zero);
    buffer.finalizeUtterance();
    expect(calls, 1);
  });

  test('DSP delivers queued frames before done', () async {
    final dsp = IsolateAudioAnalysisEngine();
    addTearDown(dsp.dispose);
    final frames = await dsp
        .analyze(
          Stream.value(
            AudioChunk(
              samples: Float32List(2048),
              sampleRate: 16000,
              channelCount: 1,
              timestamp: Duration.zero,
            ),
          ),
        )
        .toList();
    expect(frames, hasLength(3));
  });

  test('word errors account for blank hypotheses and all edit types', () {
    expect(wordErrors('a b', ''), (substitutions: 0, deletions: 2, insertions: 0));
    expect(wordErrors('a b', 'x b c'), (substitutions: 1, deletions: 0, insertions: 1));
    expect(corpusWer(['a b', 'c'], ['', 'c']), closeTo(2 / 3, .001));
  });

  test('benchmark counts only rendered samples and splits result kinds', () {
    final r = LatencyRecorder()..onChunk(Duration.zero, Duration.zero);
    for (final done in [false, false, true]) {
      r.onResult(
        SpeechRecognitionResult(
          text: 'hi',
          start: Duration.zero,
          end: Duration.zero,
          isFinal: done,
          inferenceStartedAt: DateTime.now(),
        ),
      );
      if (r.samples.length > 1) r.markRendered(r.samples.last);
    }
    final data = jsonDecode(r.toJson(engine: 'mock', language: 'id'));
    expect(data['language'], 'id');
    expect(data['partial']['end_to_end']['n'], 1);
    expect(data['final']['inference']['n'], 1);
    expect(data['samples'][0]['end_to_end_ms'], isNull);
  });
}
