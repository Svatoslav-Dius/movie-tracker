import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../workers/release_check_worker.dart';

Future<void> showBackgroundSyncSheet(BuildContext context) async {
  await NotificationService.instance.requestPermission();
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.notifications_active_outlined),
                SizedBox(width: 10),
                Text(
                  'Фонова перевірка релізів',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'WorkManager автоматично перевіряє нові релізи TMDB раз на 24 години (за наявності мережі та достатнього заряду батареї). Клік на сповіщення відкриває деталі фільму.',
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await ReleaseCheckWorker.triggerOneTimeCheck();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Фонову задачу WorkManager заплановано (сповіщення надійде за кілька секунд — додаток можна згорнути).',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.work_history_outlined),
              label: const Text('Запустити фоновий Worker (WorkManager)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                final movie =
                    await ReleaseCheckWorker.checkAndNotifyNewRelease();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Сповіщення для «${movie.title}» надіслано. Натисніть на нього у шторці!',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.send_outlined),
              label: const Text('Перевірити реліз і надіслати зараз'),
            ),
          ],
        ),
      );
    },
  );
}
