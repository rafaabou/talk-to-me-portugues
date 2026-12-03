import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../services/street_cards_service.dart';
import '../services/ui_text.dart';

/// Two-tap capture of an overheard phrase (feature 1). The phrase is stored
/// locally and queued into FSRS immediately.
Future<bool> showQuickCapture(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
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
  final _pt = TextEditingController();
  final _en = TextEditingController();
  final _ar = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _pt.dispose();
    _en.dispose();
    _ar.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final pt = _pt.text.trim();
    if (pt.isEmpty || _saving) return;
    setState(() => _saving = true);
    await StreetCardsService.instance.add(
      pt: pt,
      en: _en.text,
      ar: _ar.text,
      note: _note.text,
      source: 'quick_capture',
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AppState>().lang;
    final insets = MediaQuery.of(context).viewInsets;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + insets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            uiText(
              lang,
              ar: 'التقط عبارة',
              pt: 'Capturar frase',
              other: 'Capture a phrase',
            ),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pt,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: uiText(
                lang,
                ar: 'بالبرتغالية *',
                pt: 'Português *',
                other: 'Portuguese *',
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _en,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: uiText(
                lang,
                ar: 'بالإنجليزية',
                pt: 'Inglês',
                other: 'English',
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _ar,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: uiText(
                lang,
                ar: 'بالعربية',
                pt: 'Árabe',
                other: 'Arabic',
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _note,
            decoration: InputDecoration(
              labelText: uiText(
                lang,
                ar: 'ملاحظة (اختياري)',
                pt: 'Nota (opcional)',
                other: 'Note (optional)',
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.add),
            label: Text(
              uiText(
                lang,
                ar: 'حفظ في البطاقات',
                pt: 'Salvar nos cartões',
                other: 'Save to cards',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
