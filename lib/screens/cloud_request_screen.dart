import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../services/pickup_navigation.dart';
import 'location_picker_screen.dart';
import 'package:image_picker/image_picker.dart';
import '../data/collection_repository.dart';
import '../models/collection.dart';
import '../widgets/common.dart';
import '../widgets/cloud_widgets.dart';

class CloudRequestScreen extends StatefulWidget {
  const CloudRequestScreen({
    super.key,
    required this.repository,
    required this.user,
  });
  final CollectionRepository repository;
  final UserProfile user;
  @override
  State<CloudRequestScreen> createState() => _CloudRequestScreenState();
}

class _CloudRequestScreenState extends State<CloudRequestScreen> {
  final form = GlobalKey<FormState>();
  final materials = <String>{};
  late final address = TextEditingController(text: widget.user.address);
  late final area = TextEditingController(text: widget.user.area);
  late LatLng? homePin = pickupPoint(
    widget.user.latitude,
    widget.user.longitude,
  );
  final notes = TextEditingController();
  int bags = 1;
  DateTime? date;
  String photo = '';
  String? error;
  bool busy = false;
  bool choosingPhoto = false;
  @override
  void dispose() {
    for (final c in [address, area, notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> choosePhoto() async {
    if (busy || choosingPhoto) return;
    setState(() => choosingPhoto = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 55,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 200000) {
        throw const WorkflowFailure(
          'Choose a smaller photo (up to 200 KB). The photo is optional.',
        );
      }
      if (mounted) setState(() => photo = base64Encode(bytes));
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => choosingPhoto = false);
    }
  }

  Future<void> chooseHomePin() async {
    final point = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(builder: (_) => LocationPickerScreen(initial: homePin)),
    );
    if (point == null || !mounted) return;
    setState(() {
      homePin = point;
      error = null;
    });
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    if (materials.isEmpty) {
      setState(() => error = 'Choose at least one material.');
      return;
    }
    if (date == null) {
      setState(() => error = 'Choose your preferred date.');
      return;
    }
    final pin = homePin;
    if (pin == null) {
      setState(() => error = 'Choose the home pin for this pickup address.');
      return;
    }
    final payload = <String, dynamic>{
      'materials': materials.toList(),
      'bags': bags,
      'address': address.text.trim(),
      'area': area.text.trim().toLowerCase(),
      'latitude': pin.latitude,
      'longitude': pin.longitude,
      'preferredDate': Timestamp.fromDate(date!),
      'notes': notes.text.trim(),
      'photo': photo,
    };
    try {
      validateRequestInput(payload);
    } catch (e) {
      setState(() => error = workflowError(e));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final id = await widget.repository.createRequest(widget.user, payload);
      if (mounted) Navigator.of(context).pop(id);
    } catch (e) {
      if (mounted) setState(() => error = workflowError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Request pickup')),
      body: Form(
        key: form,
        child: PageBody(
          maxWidth: 780,
          children: [
            const SectionTitle(
              'Get your recyclables ready.',
              subtitle:
                  'Send your request. Available trips are assigned automatically; check the saved request for its confirmed date.',
            ),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '01  What would you like to recycle?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final material in ['plastic', 'paper', 'cardboard'])
                        FilterChip(
                          key: Key('cloud-material-$material'),
                          label: Text(titleCase(material)),
                          selected: materials.contains(material),
                          onSelected: busy
                              ? null
                              : (selected) => setState(() {
                                  if (selected) {
                                    materials.add(material);
                                  } else {
                                    materials.remove(material);
                                  }
                                }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<int>(
                    initialValue: bags,
                    decoration: const InputDecoration(
                      labelText: 'Estimated bags / boxes',
                    ),
                    items: [
                      for (var n = 1; n <= 10; n++)
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: busy ? null : (v) => setState(() => bags = v!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '02  Where and when?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    key: const Key('cloud-address'),
                    controller: address,
                    onChanged: (_) {
                      if (homePin != null) setState(() => homePin = null);
                    },
                    enabled: !busy,
                    maxLength: 300,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Pickup address',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter your pickup address.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: area,
                    enabled: !busy,
                    maxLength: 60,
                    decoration: const InputDecoration(
                      labelText: 'Area',
                      helperText: 'Neighbourhood or town for this pickup',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter the area.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('cloud-date'),
                    onPressed: busy
                        ? null
                        : () async {
                            final now = DateTime.now();
                            final today = DateTime(
                              now.year,
                              now.month,
                              now.day,
                            );
                            final picked = await showDatePicker(
                              context: context,
                              firstDate: today,
                              lastDate: today.add(const Duration(days: 90)),
                              initialDate:
                                  date ?? today.add(const Duration(days: 1)),
                            );
                            if (picked != null && mounted) {
                              setState(() => date = picked);
                            }
                          },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      date == null ? 'Choose preferred date' : dateLabel(date),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'The preferred date is not a confirmed booking.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    key: const Key('choose-home-pin'),
                    onPressed: busy ? null : chooseHomePin,
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: Text(
                      homePin == null
                          ? 'Choose home pin on map'
                          : 'Check or change home pin',
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, ?current],
                    ),
                    child: Text(
                      homePin == null
                          ? 'Mark the entrance so your collector can find the right home.'
                          : 'Home pin ready for this pickup address.',
                      key: ValueKey(homePin != null),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '03  Anything else?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: notes,
                    enabled: !busy,
                    maxLength: 250,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy || choosingPhoto ? null : choosePhoto,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      choosingPhoto ? 'Opening photos…' : 'Add optional photo',
                    ),
                  ),
                  if (photo.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Image.memory(
                      base64Decode(photo),
                      height: 180,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Text(
                        'Unable to preview this photo. Remove it and choose another.',
                      ),
                    ),
                    TextButton(
                      onPressed: busy ? null : () => setState(() => photo = ''),
                      child: const Text('Remove photo'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton(
              key: const Key('cloud-submit'),
              onPressed: busy || choosingPhoto ? null : submit,
              child: Text(busy ? 'Saving request…' : 'Send pickup request'),
            ),
            const SizedBox(height: 12),
            Text(
              'This project coordinates sample collection work. A request is confirmed only after coordinator scheduling.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
