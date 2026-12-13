import 'package:flutter/material.dart';

import '../../domain/transcript_segment.dart';

String _ts(double s) {
  final m = (s ~/ 60).toString().padLeft(2, '0');
  final sec = (s.floor() % 60).toString().padLeft(2, '0');
  return '[$m:$sec]';
}

/// Final segments are fixed; the single partial is replaced in place.
class TranscriptView extends StatefulWidget {
  const TranscriptView({super.key, required this.segments, this.partial = ''});
  final List<TranscriptSegment> segments;
  final String partial;

  @override
  State<TranscriptView> createState() => _TranscriptViewState();
}

class _TranscriptViewState extends State<TranscriptView> {
  final _scroll = ScrollController();
  bool _following = true;
  void _latest() {
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  @override
  void didUpdateWidget(TranscriptView old) {
    super.didUpdateWidget(old);
    if (!_following ||
        (old.partial == widget.partial && old.segments.length == widget.segments.length)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _following) _latest();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 18, height: 1.55);
    final grey = Theme.of(context).colorScheme.onSurfaceVariant;
    if (widget.segments.isEmpty && widget.partial.isEmpty) {
      return Center(
        child: Text('Start speaking…', style: t.copyWith(color: grey)),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            final follow = n.metrics.extentAfter < 24;
            if (_following != follow) setState(() => _following = follow);
            return false;
          },
          child: ListView(
            controller: _scroll,
            children: [
              for (final s in widget.segments)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${_ts(s.startSeconds)} ',
                          style: t.copyWith(color: grey),
                        ),
                        TextSpan(text: s.text, style: t),
                      ],
                    ),
                  ),
                ),
              if (widget.partial.isNotEmpty)
                Text(
                  '… ${widget.partial}',
                  style: t.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        if (!_following)
          Align(
            alignment: Alignment.bottomCenter,
            child: FilledButton.tonalIcon(
              icon: const Icon(Icons.arrow_downward),
              onPressed: () {
                setState(() => _following = true);
                _latest();
              },
              label: const Text('Return to live'),
            ),
          ),
      ],
    );
  }
}
