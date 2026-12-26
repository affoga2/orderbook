import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'common.dart';

/// A searchable list in a bottom sheet; returns the tapped entry.
Future<T?> showPicker<T>(
  BuildContext context, {
  required String title,
  required StreamProvider<List<T>> provider,
  required String Function(T) label,
  required String Function(T) detail,
  required String emptyMessage,
  String? addLabel,
  Future<T?> Function(BuildContext)? onAdd,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _PickerSheet<T>(
        title: title,
        provider: provider,
        label: label,
        detail: detail,
        emptyMessage: emptyMessage,
        addLabel: addLabel,
        onAdd: onAdd,
      ),
    );

class _PickerSheet<T> extends ConsumerStatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.provider,
    required this.label,
    required this.detail,
    required this.emptyMessage,
    this.addLabel,
    this.onAdd,
  });

  final String title;
  final StreamProvider<List<T>> provider;
  final String Function(T) label;
  final String Function(T) detail;
  final String emptyMessage;
  final String? addLabel;
  final Future<T?> Function(BuildContext)? onAdd;

  @override
  ConsumerState<_PickerSheet<T>> createState() => _PickerSheetState<T>();
}

class _PickerSheetState<T> extends ConsumerState<_PickerSheet<T>> {
  String _search = '';

  Future<void> _add() async {
    final added = await widget.onAdd!(context);
    if (added != null && mounted) Navigator.pop(context, added);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: FractionallySizedBox(
          heightFactor: 0.85,
          child: Column(children: [
            Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            SearchField(
              hint: 'Search',
              onChanged: (s) => setState(() => _search = s.trim().toLowerCase()),
            ),
            if (widget.onAdd != null)
              ListTile(
                leading: const Icon(Icons.add),
                title: Text(widget.addLabel!),
                onTap: _add,
              ),
            Expanded(
              child: AsyncBody(
                value: ref.watch(widget.provider),
                builder: (all) {
                  final shown = all
                      .where((e) => widget.label(e).toLowerCase().contains(_search))
                      .toList();
                  if (shown.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(all.isEmpty ? widget.emptyMessage : 'No matches.'),
                    );
                  }
                  return ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, i) => ListTile(
                      title: Text(widget.label(shown[i])),
                      subtitle: Text(widget.detail(shown[i])),
                      onTap: () => Navigator.pop(context, shown[i]),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      );
}
