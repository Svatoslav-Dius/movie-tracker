import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/local/watchlist_dao.dart';
import '../data/local/watchlist_entity.dart';
import '../data/security/secure_storage.dart';
import '../navigation/navigation_routes.dart';
import '../widgets/token_dialog.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  String? _maskedToken;

  @override
  void initState() {
    super.initState();
    _loadTokenStatus();
    WatchlistDao.instance.refresh();
  }

  Future<void> _loadTokenStatus() async {
    final masked = await SecureStorage.instance.getMaskedToken();
    if (mounted) {
      setState(() => _maskedToken = masked);
    }
  }

  String _formatDate(int millis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd.$mm.${dt.year} $hh:$min';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dao = WatchlistDao.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Список перегляду (SQLite)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              const CatalogRoute().go(context);
            }
          },
        ),
      ),
      body: Column(
        children: [
          // Картка статусу шифрованого сховища TMDB-токена
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Card(
              color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: Icon(
                  _maskedToken != null ? Icons.verified_user : Icons.lock_open,
                  color: _maskedToken != null
                      ? Colors.greenAccent
                      : colorScheme.onSecondaryContainer,
                ),
                title: const Text(
                  'TMDB Bearer Token (SecureStorage)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: Text(
                  _maskedToken != null
                      ? 'Зашифровано: $_maskedToken'
                      : 'Не задано — натисніть, щоб зберегти',
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final changed = await showTmdbTokenDialog(context);
                    if (changed) await _loadTokenStatus();
                  },
                  child: Text(_maskedToken != null ? 'Змінити' : 'Додати'),
                ),
              ),
            ),
          ),
          // Реактивний список фільмів із таблиці watchlist
          Expanded(
            child: StreamBuilder<List<WatchlistEntity>>(
              stream: dao.watchAll(),
              initialData: dao.currentItems,
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];

                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bookmark_border, size: 64),
                          const SizedBox(height: 16),
                          Text(
                            'Список перегляду порожній',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Натисніть іконку закладки на фільмі в каталозі, щоб зберегти його в локальну БД.',
                            style: Theme.of(context).textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        onTap: () {
                          MovieDetailRoute(
                            movieId: item.movieId,
                            meta: const MovieTransitionMeta(
                              sourceLabel: 'Список перегляду (SQLite)',
                            ),
                          ).push(context);
                        },
                        leading: CircleAvatar(
                          backgroundColor: colorScheme.primaryContainer,
                          foregroundColor: colorScheme.onPrimaryContainer,
                          child: Text(
                            item.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        title: Text(
                          '${item.title} (${item.year})',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${item.genre} • Додано: ${_formatDate(item.addedAt)}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Видалити зі списку',
                          onPressed: () async {
                            await dao.deleteByMovieId(item.movieId);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '«${item.title}» видалено зі списку',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
