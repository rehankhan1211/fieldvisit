import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/visit_bloc.dart';
import '../bloc/visit_event.dart';
import '../data/models/visit.dart';

class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({super.key});

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameController = TextEditingController();
  final _notesController = TextEditingController();

  VisitOutcome? _selectedOutcome;
  bool _showOutcomeError = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _shopNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _saveVisit() {
    if (_isSubmitting) return;

    final isFormValid = _formKey.currentState?.validate() ?? false;
    final hasOutcome = _selectedOutcome != null;

    setState(() {
      _showOutcomeError = !hasOutcome;
    });

    if (!isFormValid || !hasOutcome) return;

    setState(() {
      _isSubmitting = true;
    });

    context.read<VisitBloc>().add(
      AddVisitRequested(
        shopName: _shopNameController.text.trim(),
        outcome: _selectedOutcome!,
        notes: _notesController.text.trim(),
      ),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Log a Visit')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.offline_pin_outlined,
                          size: 20,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Visits are saved locally right away with Pending Sync status.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _shopNameController,
                    autofocus: true,
                    textInputAction: TextInputAction.next,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Shop name *',
                      hintText: 'e.g. Sunrise Mart',
                      prefixIcon: Icon(Icons.storefront_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Please enter the shop name.';
                      }
                      if (trimmed.length < 2) {
                        return 'Shop name must be at least 2 characters.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Outcome *',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: VisitOutcome.values.map((outcome) {
                      final isSelected = _selectedOutcome == outcome;
                      return ChoiceChip(
                        label: Text(outcome.label),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedOutcome = selected ? outcome : null;
                            if (_selectedOutcome != null) {
                              _showOutcomeError = false;
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  if (_showOutcomeError) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Please select a visit outcome.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 4,
                    maxLength: 500,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                      hintText:
                          'Add key details, order items, or follow-up date...',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _saveVisit,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save Visit'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
