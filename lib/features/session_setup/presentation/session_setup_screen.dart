import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../practice/domain/practice_session.dart';
import '../../practice/presentation/practice_screen.dart';

class SessionSetupScreen extends StatefulWidget {
  const SessionSetupScreen({super.key});

  @override
  State<SessionSetupScreen> createState() => _SessionSetupScreenState();
}

class _SessionSetupScreenState extends State<SessionSetupScreen> {
  final _title = TextEditingController(text: 'Practice');
  final _scriptFocus = FocusNode();
  final _script = TextEditingController();
  final _keywords = TextEditingController();
  String _lang = 'en';
  PracticeMode _mode = PracticeMode.free;
  double _minutes = 3;

  @override
  void dispose() {
    _title.dispose();
    _script.dispose();
    _scriptFocus.dispose();
    _keywords.dispose();
    super.dispose();
  }

  bool _missing = false;
  void _start() {
    if (_mode == PracticeMode.script && _script.text.trim().isEmpty) {
      setState(() => _missing = true);
      _scriptFocus.requestFocus();
      return;
    }
    final kws = _keywords.text
        .split(RegExp(r'[,\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final script = _mode == PracticeMode.script ? _script.text.trim() : '';
    final config = SessionConfig(
      title: _title.text.trim().isEmpty ? 'Practice' : _title.text.trim(),
      language: _lang,
      mode: _mode,
      targetDurationSeconds: _mode == PracticeMode.pitch ? _minutes * 60 : null,
      script: script.isEmpty ? null : script,
      keywords: kws,
    );
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => PracticeScreen(config: config)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New rehearsal')),
      body: StudioBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Session details', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _title,
                      decoration: const InputDecoration(labelText: 'Session title'),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _lang,
                      decoration: const InputDecoration(labelText: 'Language'),
                      items: const [
                        DropdownMenuItem(value: 'en', child: Text('English')),
                        DropdownMenuItem(value: 'id', child: Text('Indonesian')),
                      ],
                      onChanged: (v) => setState(() => _lang = v ?? 'en'),
                    ),
                    const Divider(height: 44),
                    Text('Practice mode', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final mode in PracticeMode.values)
                          ChoiceChip(
                            showCheckmark: false,
                            selectedColor: Theme.of(context).colorScheme.primaryContainer,
                            side: _mode == mode
                                ? BorderSide(color: Theme.of(context).colorScheme.primary)
                                : null,
                            avatar: Icon(switch (mode) {
                              PracticeMode.free => Icons.mic_none_rounded,
                              PracticeMode.script => Icons.notes_rounded,
                              PracticeMode.pitch => Icons.timer_outlined,
                            }, size: 18),
                            label: Text(switch (mode) {
                              PracticeMode.free => 'Free',
                              PracticeMode.script => 'Script',
                              PracticeMode.pitch => 'Pitch',
                            }),
                            selected: _mode == mode,
                            onSelected: (_) => setState(() {
                              _mode = mode;
                              _missing = false;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(switch (_mode) {
                      PracticeMode.free => 'Speak freely and review your delivery.',
                      PracticeMode.script => 'Compare your words with a prepared script.',
                      PracticeMode.pitch => 'Rehearse against a target time.',
                    }),
                    if (_mode == PracticeMode.pitch) ...[
                      const SizedBox(height: 16),
                      Text('Target duration: ${_minutes.round()} min'),
                      Slider(
                        value: _minutes,
                        min: 1,
                        max: 5,
                        divisions: 4,
                        onChanged: (v) => setState(() => _minutes = v),
                      ),
                    ],
                    if (_mode == PracticeMode.script) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _script,
                        focusNode: _scriptFocus,
                        minLines: 5,
                        maxLines: 10,
                        onChanged: (v) {
                          if (_missing && v.trim().isNotEmpty) {
                            setState(() => _missing = false);
                          }
                        },
                        decoration: InputDecoration(
                          errorText: _missing ? 'Enter your script to continue' : null,
                          labelText: 'Script',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: _keywords,
                      maxLines: 3,
                      minLines: 1,
                      decoration: const InputDecoration(
                        labelText: 'Key points',
                        helperText: 'Optional. Separate points with commas or new lines.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.mic_rounded),
                label: const Text('Start practice'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
