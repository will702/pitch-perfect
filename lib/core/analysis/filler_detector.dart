import 'text_normalizer.dart';

const defaultFillers = <String>[
  // English hesitation sounds, including the spellings the ASR emits.
  'um', 'umm', 'uhm', 'uh', 'uhh', 'er', 'erm', 'ehm', 'hmm',
  // English discourse markers.
  'like', 'actually', 'basically', 'you know',
  // Indonesian. 'jadi' and 'mungkin' are left out: they are ordinary words.
  'eh', 'emm', 'eem', 'eee', 'anu', 'kayak',
];

/// Words that are fillers only in some positions. A guard returns false when
/// the neighbouring tokens show the word is used with its normal meaning.
final _guards = <String, bool Function(List<String> t, int i)>{
  'like': _likeIsFiller,
  // "mm-hmm" tokenizes to "mm hmm" and means "yes", not hesitation.
  'hmm': (t, i) => i == 0 || t[i - 1] != 'mm',
};

const _beforeRealLike = {
  'i', 'we', 'you', 'they', 'would', 'do', "don't", 'did', "didn't", 'does',
  "doesn't", 'to', 'feel', 'feels', 'felt', 'look', 'looks', 'looked',
  'sound', 'sounds', 'seem', 'seems', 'taste', 'tastes', 'something',
  'nothing', 'anything', 'just', 'much', 'more', 'most', 'looking',
  "i'd", "we'd", "they'd", "you'd", 'people', 'users', 'customers',
};

const _afterRealLike = {
  'a', 'an', 'the', 'to', 'this', 'that', 'these', 'those', 'my', 'your',
  'our', 'his', 'her', 'their', 'it', 'me', 'us', 'them', 'him', 'you',
  'what', 'how', 'when', 'i', 'we', 'they', 'he', 'she', 'being', 'doing',
};

bool _likeIsFiller(List<String> t, int i) {
  if (i > 0 && _beforeRealLike.contains(t[i - 1])) return false;
  if (i + 1 < t.length && _afterRealLike.contains(t[i + 1])) return false;
  return true;
}

/// Rule-based, approximate (ARCHITECTURE §11). Multi-word phrases are matched
/// first, longest phrase wins; tokens are never double-counted. Ambiguous
/// words such as "like" are skipped when the context shows normal usage.
class FillerDetector {
  FillerDetector([Iterable<String> fillers = defaultFillers])
      : _phrases = (fillers.map(tokenize).where((p) => p.isNotEmpty).toList()
          ..sort((a, b) => b.length.compareTo(a.length)));

  final List<List<String>> _phrases;

  /// phrase -> count in [text].
  Map<String, int> count(String text) {
    final tokens = tokenize(text);
    final out = <String, int>{};
    var i = 0;
    while (i < tokens.length) {
      var matched = false;
      for (final p in _phrases) {
        if (i + p.length > tokens.length) continue;
        var ok = true;
        for (var j = 0; j < p.length; j++) {
          if (tokens[i + j] != p[j]) {
            ok = false;
            break;
          }
        }
        if (ok && p.length == 1) {
          final guard = _guards[p[0]];
          if (guard != null && !guard(tokens, i)) ok = false;
        }
        if (ok) {
          final key = p.join(' ');
          out[key] = (out[key] ?? 0) + 1;
          i += p.length;
          matched = true;
          break;
        }
      }
      if (!matched) i++;
    }
    return out;
  }
}
