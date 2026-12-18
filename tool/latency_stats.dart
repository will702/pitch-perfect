// ignore_for_file: avoid_print
// Usage: dart run tool/latency_stats.dart <benchmark_*.json> [more.json ...]
// Reads files exported from the result screen; prints mean/median/P95.
import 'dart:convert';
import 'dart:io';

import 'package:pitch_perfect/core/benchmark/latency_recorder.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/latency_stats.dart <benchmark.json> ...');
    exit(64);
  }
  final e2e = {
    for (final k in ['partial', 'final', 'unknown']) k: <num>[],
  };
  final inf = {for (final k in e2e.keys) k: <num>[]};
  for (final path in args) {
    final j = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    if (j['engine'] == 'mock' || j['complete'] == false) {
      stderr.writeln('Excluded $path (simulated or incomplete)');
      continue;
    }
    if (j['engine'] == null) stderr.writeln('Check provenance of legacy export $path');
    for (final s in j['samples'] as List) {
      final m = s as Map<String, dynamic>;
      final kind = switch (m['isFinal']) {
        true => 'final',
        false => 'partial',
        _ => 'unknown',
      };
      if (m['end_to_end_ms'] != null) e2e[kind]!.add(m['end_to_end_ms'] as num);
      if (m['inference_ms'] != null) inf[kind]!.add(m['inference_ms'] as num);
    }
  }
  void show(String name, List<num> l) {
    if (l.isEmpty) {
      print('$name: no measured samples');
      return;
    }
    final s = latencyStats(l);
    print(
      '$name: n=${s.count} mean=${s.mean.toStringAsFixed(0)}ms '
      'median=${s.median.toStringAsFixed(0)}ms p95=${s.p95.toStringAsFixed(0)}ms',
    );
  }

  for (final kind in e2e.keys) {
    if (e2e[kind]!.isEmpty && inf[kind]!.isEmpty) continue;
    show('$kind end-to-end', e2e[kind]!);
    show('$kind inference', inf[kind]!);
  }
}
