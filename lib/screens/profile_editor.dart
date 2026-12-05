import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../services/pickup_navigation.dart';
import 'location_picker_screen.dart';
import '../data/collection_repository.dart';
import '../models/collection.dart';
import '../widgets/common.dart';
import '../widgets/cloud_widgets.dart';

class ProfileEditor extends StatefulWidget {
  const ProfileEditor({
    super.key,
    required this.repository,
    this.profile,
    required this.onSaved,
    this.onExit,
  });
  final CollectionRepository repository;
  final UserProfile? profile;
  final VoidCallback onSaved;
  final Future<void> Function()? onExit;
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  final form = GlobalKey<FormState>();
  late final fields = <String, TextEditingController>{
    'name': TextEditingController(text: widget.profile?.name ?? ''),
    'phone': TextEditingController(text: widget.profile?.phone ?? ''),
    'address': TextEditingController(text: widget.profile?.address ?? ''),
    'area': TextEditingController(text: widget.profile?.area ?? ''),
    'latitude': TextEditingController(
      text: widget.profile?.latitude?.toString() ?? '',
    ),
    'longitude': TextEditingController(
      text: widget.profile?.longitude?.toString() ?? '',
    ),
  };
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> chooseHomePin() async {
    final point = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initial: pickupPoint(
            double.tryParse(fields['latitude']!.text),
            double.tryParse(fields['longitude']!.text),
          ),
        ),
      ),
    );
    if (point == null || !mounted) return;
    setState(() {
      fields['latitude']!.text = point.latitude.toStringAsFixed(6);
      fields['longitude']!.text = point.longitude.toStringAsFixed(6);
    });
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final lat = double.tryParse(fields['latitude']!.text.trim());
    final lng = double.tryParse(fields['longitude']!.text.trim());
    if ((lat == null) != (lng == null)) {
      setState(() => error = 'Enter both coordinates, or leave both blank.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.repository.saveProfile({
        'name': fields['name']!.text.trim(),
        'phone': fields['phone']!.text.trim(),
        'address': fields['address']!.text.trim(),
        'area': fields['area']!.text.trim().toLowerCase(),
        'latitude': lat,
        'longitude': lng,
      }, create: widget.profile == null);
      if (mounted) widget.onSaved();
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
      appBar: AppBar(
        title: Text(
          widget.profile == null ? 'Complete your profile' : 'Your profile',
        ),
        actions: [
          if (widget.onExit != null)
            IconButton(
              tooltip: 'Sign out',
              onPressed: busy
                  ? null
                  : () async {
                      try {
                        await widget.onExit!();
                      } catch (e) {
                        if (context.mounted) showFailure(context, e);
                      }
                    },
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: Form(
        key: form,
        child: PageBody(
          maxWidth: 640,
          children: [
            const SectionTitle(
              'Your pickup details',
              subtitle:
                  'Save an address once, then reuse it for future requests.',
            ),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.repository.account.email),
                  const SizedBox(height: 20),
                  for (final entry in const {
                    'name': 'Full name',
                    'phone': 'Phone number',
                    'address': 'Saved pickup address',
                    'area': 'Area',
                  }.entries) ...[
                    TextFormField(
                      key: Key('profile-${entry.key}'),
                      controller: fields[entry.key],
                      enabled: !busy,
                      maxLength: entry.key == 'name'
                          ? 80
                          : entry.key == 'phone'
                          ? 20
                          : entry.key == 'address'
                          ? 300
                          : 60,
                      keyboardType: entry.key == 'phone'
                          ? TextInputType.phone
                          : TextInputType.text,
                      decoration: InputDecoration(
                        helperText: entry.key == 'area'
                            ? 'Neighbourhood or town for your pickups'
                            : null,
                        labelText:
                            entry.key == 'address' &&
                                [
                                  UserRole.collector,
                                  UserRole.centre,
                                ].contains(widget.profile?.role)
                            ? 'Address (optional)'
                            : entry.value,
                      ),
                      validator: (value) {
                        final v = value?.trim() ?? '';
                        if (v.isEmpty &&
                            entry.key == 'address' &&
                            [
                              UserRole.collector,
                              UserRole.centre,
                            ].contains(widget.profile?.role)) {
                          return null;
                        }
                        if (v.isEmpty) return 'This field is required.';
                        if (entry.key == 'name' && v.length < 2) {
                          return 'Enter your full name.';
                        }
                        if (entry.key == 'phone' &&
                            !RegExp(r'^[+0-9 ()-]{7,20}$').hasMatch(v)) {
                          return 'Enter a valid phone number.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    key: const Key('choose-home-pin'),
                    onPressed: busy ? null : chooseHomePin,
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: const Text('Choose home pin on map'),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Map location (optional)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose your home entrance on the map so the collector can find it. Coordinates below can also be entered manually.',
                  ),
                  const SizedBox(height: 12),
                  for (final name in ['latitude', 'longitude']) ...[
                    TextFormField(
                      controller: fields[name],
                      enabled: !busy,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: InputDecoration(labelText: titleCase(name)),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final n = double.tryParse(value.trim());
                        final bound = name == 'latitude' ? 90 : 180;
                        return n == null || !n.isFinite || n.abs() > bound
                            ? 'Enter a valid $name.'
                            : null;
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: busy ? null : save,
                    child: Text(busy ? 'Saving profile…' : 'Save profile'),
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
