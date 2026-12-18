import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../session_result/presentation/session_result_screen.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(sessionHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Practice history')),
      body: StudioBody(
        child: sessions.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: TextButton.icon(
              onPressed: () => ref.invalidate(sessionHistoryProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry loading history'),
            ),
          ),
          data: (list) => list.isEmpty
              ? const Center(child: Text('Finish a practice to review it here.'))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final s = list[i];
                    return Dismissible(
                      key: ValueKey(s.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Theme.of(context).colorScheme.error,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 16),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: (_) => showDialog<bool>(
                        context: context,
                        builder: (dialog) => AlertDialog(
                          title: const Text('Delete practice?'),
                          content: Text(
                            'The transcript and feedback for “${s.config.title}” will be permanently deleted.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialog, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(dialog, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      ),
                      onDismissed: (_) => ref.read(repositoryProvider).delete(s.id),
                      child: ListTile(
                        title: Text(s.config.title, style: Theme.of(context).textTheme.titleMedium),
                        minVerticalPadding: 18,
                        subtitle: Text(
                          '${s.sourceLabel}${s.complete ? "" : " · Incomplete"}\n${s.startedAt.toString().substring(0, 16)} · ${s.duration.inMinutes}m ${s.duration.inSeconds % 60}s · ${s.metrics.averageWpm.round()} WPM',
                        ),
                        trailing: Text(
                          s.metrics.overallScore?.round().toString() ?? '—',
                          style: Theme.of(context).textTheme.titleLarge!.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        onTap: () async {
                          final full = await ref.read(repositoryProvider).get(s.id);
                          if (full != null && context.mounted) {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SessionResultScreen(session: full),
                              ),
                            );
                          }
                        },
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
