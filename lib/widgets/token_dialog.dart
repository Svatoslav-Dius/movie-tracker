import 'package:flutter/material.dart';
import '../data/security/secure_storage.dart';

enum _TokenActionType { save, delete }

class _TokenDialogResult {
  final _TokenActionType type;
  final String? token;

  const _TokenDialogResult.save(this.token) : type = _TokenActionType.save;
  const _TokenDialogResult.delete()
    : type = _TokenActionType.delete,
      token = null;
}

Future<bool> showTmdbTokenDialog(BuildContext context) async {
  final currentMasked = await SecureStorage.instance.getMaskedToken();
  if (!context.mounted) return false;

  final result = await showDialog<_TokenDialogResult>(
    context: context,
    builder: (_) => _TmdbTokenDialog(currentMasked: currentMasked),
  );

  if (result == null) return false;

  if (result.type == _TokenActionType.delete) {
    await SecureStorage.instance.deleteTmdbToken();
    return true;
  }

  final value = result.token?.trim() ?? '';
  if (value.isNotEmpty) {
    await SecureStorage.instance.saveTmdbToken(value);
    return true;
  }

  return false;
}

class _TmdbTokenDialog extends StatefulWidget {
  final String? currentMasked;

  const _TmdbTokenDialog({required this.currentMasked});

  @override
  State<_TmdbTokenDialog> createState() => _TmdbTokenDialogState();
}

class _TmdbTokenDialogState extends State<_TmdbTokenDialog> {
  String _inputToken = '';

  void _closeWith(_TokenDialogResult? result) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.lock_outline),
          SizedBox(width: 8),
          Expanded(child: Text('TMDB Bearer Token')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.currentMasked != null
                  ? 'Поточний токен (зашифровано): ${widget.currentMasked}'
                  : 'Токен ще не збережено.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              obscureText: true,
              onChanged: (value) => _inputToken = value,
              onSubmitted: (_) =>
                  _closeWith(_TokenDialogResult.save(_inputToken)),
              decoration: InputDecoration(
                labelText: 'Введіть новий Bearer Token',
                hintText: 'eyJhbGciOiJIUzI1NiJ9...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.currentMasked != null)
          TextButton(
            onPressed: () => _closeWith(const _TokenDialogResult.delete()),
            child: const Text('Видалити'),
          ),
        TextButton(
          onPressed: () => _closeWith(null),
          child: const Text('Скасувати'),
        ),
        FilledButton(
          onPressed: () => _closeWith(_TokenDialogResult.save(_inputToken)),
          child: const Text('Зберегти'),
        ),
      ],
    );
  }
}
