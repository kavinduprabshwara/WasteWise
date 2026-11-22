import 'package:flutter/material.dart';
import '../data/pickup_store.dart';
import '../models/pickup_request.dart';
import '../theme.dart';
import '../widgets/common.dart';

class RequestPickupScreen extends StatefulWidget {
  const RequestPickupScreen({
    super.key,
    required this.store,
    this.initialMaterial,
  });
  final PickupStore store;
  final RecyclableMaterial? initialMaterial;
  @override
  State<RequestPickupScreen> createState() => _RequestPickupScreenState();
}

class _RequestPickupScreenState extends State<RequestPickupScreen> {
  final _form = GlobalKey<FormState>();
  final _materialsKey = GlobalKey();
  late final _address = TextEditingController(
    text: widget.store.requests.isEmpty
        ? ''
        : widget.store.requests.first.address,
  );
  final _notes = TextEditingController();
  late Set<RecyclableMaterial> _materials = {
    if (widget.initialMaterial != null) widget.initialMaterial!,
  };
  DateTime? _date;
  int _bags = 1;
  bool _submitting = false;

  @override
  void dispose() {
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    if (_submitting) return;
    if (!_form.currentState!.validate()) {
      if (_materials.isEmpty) {
        Scrollable.ensureVisible(
          _materialsKey.currentContext!,
          duration: const Duration(milliseconds: 250),
        );
      }
      return;
    }
    setState(() => _submitting = true);
    try {
      final request = widget.store.create(
        materials: _materials,
        bags: _bags,
        address: _address.text,
        preferredDate: _date!,
        notes: _notes.text,
      );
      Navigator.of(context).pop(request);
    } on ArgumentError catch (error) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Request pickup',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ),
    body: Form(
      key: _form,
      child: PageBody(
        maxWidth: 780,
        children: [
          const SectionTitle(
            'Get your recyclables ready.',
            subtitle: 'A few details now. A confirmed date comes after review.',
          ),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _StepHeading('01', 'What would you like to recycle?'),
                const SizedBox(height: 8),
                Text(
                  'Choose one or more materials.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                FormField<Set<RecyclableMaterial>>(
                  key: _materialsKey,
                  initialValue: _materials,
                  validator: (value) => value == null || value.isEmpty
                      ? 'Choose at least one material.'
                      : null,
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final type in RecyclableMaterial.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Semantics(
                            selected: _materials.contains(type),
                            child: Material(
                              color: _materials.contains(type)
                                  ? Palette.mint
                                  : Palette.canvas,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: _materials.contains(type)
                                      ? Palette.forest
                                      : Palette.line,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                key: Key('choose-${type.name}'),
                                onTap: () {
                                  setState(() {
                                    final updated = {..._materials};
                                    updated.contains(type)
                                        ? updated.remove(type)
                                        : updated.add(type);
                                    _materials = updated;
                                    field.didChange(updated);
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Icon(
                                        type.icon,
                                        color: Palette.forest,
                                        size: 28,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              type.label,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              type.hint,
                                              style: const TextStyle(
                                                color: Palette.muted,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Icon(
                                        _materials.contains(type)
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked,
                                        color: _materials.contains(type)
                                            ? Palette.forest
                                            : Palette.muted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (field.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            field.errorText!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Roughly how much?',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: Palette.line),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Remove one bag or box',
                            onPressed: _bags > 1
                                ? () => setState(() => _bags--)
                                : null,
                            icon: const Icon(Icons.remove_rounded),
                          ),
                          SizedBox(
                            width: 35,
                            child: Text(
                              '$_bags',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Add one bag or box',
                            onPressed: _bags < 10
                                ? () => setState(() => _bags++)
                                : null,
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'bags / boxes in total',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _StepHeading('02', 'Where and when?'),
                const SizedBox(height: 22),
                TextFormField(
                  key: const Key('pickup-address'),
                  controller: _address,
                  maxLines: 3,
                  minLines: 2,
                  maxLength: 350,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Pickup address',
                    hintText: 'House number, street and town',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your pickup address.'
                      : null,
                ),
                const SizedBox(height: 12),
                FormField<DateTime>(
                  validator: (_) =>
                      _date == null ? 'Choose your preferred date.' : null,
                  builder: (field) => InkWell(
                    key: const Key('preferred-date'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);
                      final lastDate = today.add(const Duration(days: 90));
                      final initialDate =
                          _date != null &&
                              !_date!.isBefore(today) &&
                              !_date!.isAfter(lastDate)
                          ? _date!
                          : today.add(const Duration(days: 1));
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: initialDate,
                        firstDate: today,
                        lastDate: lastDate,
                        helpText: 'CHOOSE YOUR PREFERRED DATE',
                      );
                      if (selected == null || !mounted) return;
                      setState(() => _date = selected);
                      field.didChange(selected);
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Preferred pickup date',
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                        suffixIcon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                        ),
                        errorText: field.errorText,
                      ),
                      child: Text(
                        _date == null ? 'Choose a date' : displayDate(_date!),
                        style: TextStyle(
                          color: _date == null
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'This is your preference. The collection team confirms the actual pickup date.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _StepHeading('03', 'Anything else to know?'),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('pickup-notes'),
                  controller: _notes,
                  maxLines: 3,
                  maxLength: 250,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'For example: use the side entrance',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const Key('submit-request'),
            onPressed: _submitting ? null : _submit,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Send pickup request'),
          ),
          const SizedBox(height: 14),
          Text(
            'Demo only - No real collector will be contacted.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    ),
  );
}

class _StepHeading extends StatelessWidget {
  const _StepHeading(this.number, this.title);
  final String number, title;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: Palette.mint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          number,
          style: const TextStyle(
            color: Palette.forest,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
    ],
  );
}
