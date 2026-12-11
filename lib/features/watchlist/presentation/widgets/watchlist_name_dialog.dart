import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/watchlist_controller.dart';
import '../../domain/watchlist.dart';

/// Create a watchlist, or rename [existing]. Validation errors (empty, too
/// long, duplicate name) are shown inline and keep the dialog open.
Future<void> showWatchlistNameDialog(BuildContext context, {Watchlist? existing}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _WatchlistNameDialog(existing: existing),
  );
}

class _WatchlistNameDialog extends ConsumerStatefulWidget {
  const _WatchlistNameDialog({this.existing});

  final Watchlist? existing;

  @override
  ConsumerState<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends ConsumerState<_WatchlistNameDialog> {
  late final TextEditingController _text = TextEditingController(text: widget.existing?.name);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final controller = ref.read(watchlistsProvider.notifier);
    final existing = widget.existing;
    final error = existing == null ? controller.create(_text.text) : controller.rename(existing.id, _text.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final renaming = widget.existing != null;
    return AlertDialog(
      title: Text(renaming ? 'Rename watchlist' : 'New watchlist'),
      content: TextField(
        controller: _text,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        maxLength: WatchlistsController.maxNameLength + 8, // soft cap; the controller enforces the real limit
        buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
        decoration: InputDecoration(hintText: 'e.g. Banking', errorText: _error, errorMaxLines: 2),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: _submit, child: Text(renaming ? 'Save' : 'Create')),
      ],
    );
  }
}
