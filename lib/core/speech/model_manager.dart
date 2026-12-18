import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class WhisperModelPaths {
  final String encoder, decoder, tokens;
  const WhisperModelPaths(this.encoder, this.decoder, this.tokens);
}

/// Downloads the fine-tuned verbatim Whisper-tiny (English, int8) once; inference is on-device.
/// The model folder name changed so devices holding the stock model fetch the new one.
class ModelManager {
  ModelManager({this.baseUrl = _defaultBase, this.dirOverride});

  static const _defaultBase =
      'https://huggingface.co/alexcsl10/pitchperfect-whisper-tiny-verbatim/resolve/$revision';
  // Fine-tuned run 3 (training/results/RUNS.md). tiny-tokens.txt is identical
  // to the stock sherpa-onnx Whisper-tiny tokens file.
  static const revision = '0a5cb747bcd0867a3672fb18f43799a034311fcb';
  static const _manifest = {
    'tiny-encoder.int8.onnx': (
      12926470,
      '146ecdedc9718c0af1e53e6b436a695c0af1013768d853b2d6ec7775fd0bb5f8',
    ),
    'tiny-decoder.int8.onnx': (
      89846458,
      'de2c8d31e2cd10bbf21dbabcd431a037ee4d07be7d9e382014216a48adae0ae8',
    ),
    'tiny-tokens.txt': (816730, 'b34b360dbb493e781e479794586d661700670d65564001f23024971d1f2fa126'),
  };
  HttpClient? _client;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    _client?.close(force: true);
  }

  static Future<bool> _valid(File file, String name) async {
    final (size, hash) = _manifest[name]!;
    if (!await file.exists() || await file.length() != size) return false;
    return Isolate.run(() async => (await sha256.bind(file.openRead()).first).toString() == hash);
  }

  final String baseUrl;
  final Directory? dirOverride;

  Future<Directory> _dir() async {
    final d =
        dirOverride ??
        Directory(p.join((await getApplicationSupportDirectory()).path, 'models', 'whisper-tiny-verbatim'));
    await d.create(recursive: true);
    return d;
  }

  Future<WhisperModelPaths?> locate() async {
    final d = await _dir();
    final paths = [for (final f in _manifest.keys) File(p.join(d.path, f))];
    for (final f in paths) {
      if (!await _valid(f, p.basename(f.path))) return null;
    }
    return WhisperModelPaths(paths[0].path, paths[1].path, paths[2].path);
  }

  /// Returns paths, downloading missing files. [onProgress] gets 0..1.
  Future<WhisperModelPaths> ensure(void Function(double) onProgress) async {
    final d = await _dir();
    final client = _client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    const timeout = Duration(seconds: 30);
    final total = _manifest.values.fold<int>(0, (sum, v) => sum + v.$1);
    var done = 0;
    try {
      for (final f in _manifest.keys) {
        if (_cancelled) throw StateError('Download cancelled');
        final target = File(p.join(d.path, f));
        final size = _manifest[f]!.$1;
        if (await _valid(target, f)) {
          done += size;
          continue;
        }
        onProgress(done / total);
        final part = File('${target.path}.part');
        try {
          final req = await client.getUrl(Uri.parse('$baseUrl/$f')).timeout(timeout);
          final res = await req.close().timeout(timeout);
          if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode} for $f');
          var received = 0;
          await res
              .timeout(timeout)
              .map((chunk) {
                received += chunk.length;
                if (received > size) throw FormatException('Unexpected size for $f');
                onProgress((done + received) / total);
                return chunk;
              })
              .pipe(part.openWrite());
          if (!await _valid(part, f)) throw FormatException('Incomplete or damaged model file: $f');
          await part.rename(target.path);
          done += size;
        } finally {
          if (await part.exists()) await part.delete();
        }
      }
    } finally {
      client.close(force: true);
      _client = null;
    }
    final paths = [for (final f in _manifest.keys) p.join(d.path, f)];
    return WhisperModelPaths(paths[0], paths[1], paths[2]);
  }
}
