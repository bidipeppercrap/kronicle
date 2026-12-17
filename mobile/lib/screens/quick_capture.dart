import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../theme/theme.dart';

/// The core loop of an ideas vault: getting an idea in must be ONE step, not a
/// form with a type picker (DESIGN.md). Name + optional note → a `stub` of type
/// `lore` (the server defaults), corrected later at triage. Returns true if
/// something was captured, so the caller can refresh.
Future<bool> showQuickCapture(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => const _QuickCaptureSheet(),
  );
  return result ?? false;
}

class _QuickCaptureSheet extends StatefulWidget {
  const _QuickCaptureSheet();

  @override
  State<_QuickCaptureSheet> createState() => _QuickCaptureSheetState();
}

class _QuickCaptureSheetState extends State<_QuickCaptureSheet> {
  final _name = TextEditingController();
  final _note = TextEditingController();
  final _noteFocus = FocusNode();
  bool _noteOpen = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final note = _note.text.trim();
      await ApiClient.instance.createEntity({
        'name': name,
        if (note.isNotEmpty) 'summary': note,
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not capture this idea. $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = KronicleColors.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Capture an idea',
                style: TextStyle(
                  fontFamily: KronicleTheme.prose,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Save a stub now and fill in the details later.',
                style: TextStyle(fontSize: 13, color: colors.inkMuted),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _name,
                autofocus: true,
                readOnly: _saving,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _capture(),
                decoration: const InputDecoration(
                  labelText: 'Name your idea',
                  prefixIcon: Icon(Icons.edit_outlined, size: 20),
                ),
              ),
              if (_noteOpen) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _note,
                  focusNode: _noteFocus,
                  readOnly: _saving,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: colors.rejected)),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: _noteOpen
                      ? WrapAlignment.end
                      : WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (!_noteOpen)
                      TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () {
                                setState(() => _noteOpen = true);
                                _noteFocus.requestFocus();
                              },
                        icon: const Icon(Icons.notes, size: 18),
                        label: const Text('Add a note'),
                      ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _name,
                      builder: (_, value, _) => FilledButton.icon(
                        onPressed: _saving || value.text.trim().isEmpty
                            ? null
                            : _capture,
                        icon: _saving
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.add, size: 18),
                        label: const Text('Capture'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
