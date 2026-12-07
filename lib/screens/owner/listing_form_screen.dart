import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/geo.dart';
import '../../core/theme.dart';
import '../../core/tiles.dart';
import '../../models.dart';
import '../../services/data_service.dart';

/// Create or edit a listing: info, prices, utilities, location, photos per section.
class ListingFormScreen extends StatefulWidget {
  final AppUser owner;
  final Listing? existing;
  const ListingFormScreen({super.key, required this.owner, this.existing});
  @override
  State<ListingFormScreen> createState() => _ListingFormScreenState();
}

class _ListingFormScreenState extends State<ListingFormScreen> {
  late final Listing l;
  late final bool isNew;
  late final List<double> oldPrice;
  late final int oldRooms;
  final _key = GlobalKey<FormState>();
  bool saving = false;
  String? uploading;

  late final name = TextEditingController(text: l.name);
  late final address = TextEditingController(text: l.address);
  late final desc = TextEditingController(text: l.description);
  late final rent = TextEditingController(
    text: l.monthlyRent == 0 ? '' : '${l.monthlyRent.round()}',
  );
  late final deposit = TextEditingController(
    text: l.deposit == 0 ? '' : '${l.deposit.round()}',
  );
  late final other = TextEditingController(
    text: l.otherFees == 0 ? '' : '${l.otherFees.round()}',
  );
  late final rooms = TextEditingController(text: '${l.availableRooms}');
  late final rules = TextEditingController(text: l.houseRules);
  late final curfew = TextEditingController(text: l.curfew);
  late final Map<String, TextEditingController> fees = {
    for (final k in utilityKeys.keys)
      k: TextEditingController(
        text: l.utilities[k]!.fee == 0 ? '' : '${l.utilities[k]!.fee.round()}',
      ),
  };

  @override
  void initState() {
    super.initState();
    isNew = widget.existing == null;
    l =
        widget.existing ??
        Listing(
          id: FirebaseFirestore.instance.collection('listings').doc().id,
          ownerId: widget.owner.uid,
          ownerName: widget.owner.name,
          lat: catsuLatLng.latitude,
          lng: catsuLatLng.longitude,
        );
    oldPrice = [l.monthlyRent, l.deposit, l.otherFees];
    oldRooms = l.availableRooms;
  }

  double _d(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  Future<void> _addPhoto(String section) async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (x == null) return;
    setState(() => uploading = section);
    try {
      final ref = FirebaseStorage.instance.ref(
        'listings/${l.ownerId}/${l.id}/${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      await ref.putData(
        await x.readAsBytes(),
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final url = await ref.getDownloadURL();
      setState(() => l.images[section]!.add(url));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => uploading = null);
    }
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    if (l.roomTypes.isEmpty) {
      _msg('Choose at least one room type.');
      return;
    }
    if (travelFor(l.lat, l.lng).straightKm > serviceRadiusKm) {
      _msg(
        'This location is outside the CatSU Virac area. Move the pin closer to the campus.',
      );
      return;
    }
    l
      ..name = name.text.trim()
      ..address = address.text.trim()
      ..description = desc.text.trim()
      ..monthlyRent = _d(rent)
      ..deposit = _d(deposit)
      ..otherFees = _d(other)
      ..availableRooms = int.tryParse(rooms.text.trim()) ?? 0
      ..houseRules = rules.text.trim()
      ..curfew = curfew.text.trim();
    for (final k in utilityKeys.keys) {
      l.utilities[k]!.fee = _d(fees[k]!);
    }
    setState(() => saving = true);
    try {
      final changed =
          isNew ||
          oldPrice[0] != l.monthlyRent ||
          oldPrice[1] != l.deposit ||
          oldPrice[2] != l.otherFees;
      await DataService.saveListing(l, isNew: isNew, priceChanged: changed);
      if (!isNew &&
          oldRooms == 0 &&
          l.availableRooms > 0 &&
          l.status == 'approved') {
        await DataService.postRoomAlert(l, 'rooms_available', l.availableRooms);
      }
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isNew
                  ? 'Listing approved and published. A notification was sent.'
                  : 'Listing updated.',
            ),
          ),
        );
      }
    } catch (e) {
      _msg('Could not save: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  String? _req(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  Widget _h(String t) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(t, style: Theme.of(context).textTheme.titleLarge),
  );

  @override
  Widget build(BuildContext context) {
    final point = LatLng(l.lat, l.lng);
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'New listing' : 'Edit listing')),
      body: Form(
        key: _key,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _h('Basic info'),
                TextFormField(
                  controller: name,
                  validator: _req,
                  decoration: const InputDecoration(
                    labelText: 'Boarding house name',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: address,
                  validator: _req,
                  decoration: const InputDecoration(
                    labelText: 'Address / landmark',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: desc,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                _h('Who can stay'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final e in genderLabels.entries)
                      ChoiceChip(
                        label: Text(e.value),
                        selected: l.gender == e.key,
                        onSelected: (_) => setState(() => l.gender = e.key),
                      ),
                  ],
                ),
                _h('Room types'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in roomTypeOptions)
                      FilterChip(
                        label: Text(t),
                        selected: l.roomTypes.contains(t),
                        onSelected: (on) => setState(
                          () => on ? l.roomTypes.add(t) : l.roomTypes.remove(t),
                        ),
                      ),
                  ],
                ),
                _h('Prices (you can change these anytime)'),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: rent,
                        validator: _req,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Monthly rent ₱',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: deposit,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Deposit ₱',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: other,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Other fees ₱',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: rooms,
                        validator: _req,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Rooms available',
                        ),
                      ),
                    ),
                  ],
                ),
                _h('Water, electricity & Wi-Fi'),
                for (final e in utilityKeys.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(width: 90, child: Text(e.value)),
                        Expanded(
                          child: CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Has it'),
                            value: l.utilities[e.key]!.available,
                            onChanged: (v) => setState(
                              () => l.utilities[e.key]!.available = v ?? false,
                            ),
                          ),
                        ),
                        Expanded(
                          child: CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text('In rent'),
                            value: l.utilities[e.key]!.included,
                            onChanged: (v) => setState(
                              () => l.utilities[e.key]!.included = v ?? false,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: fees[e.key],
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: '₱/mo',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                _h('House rules'),
                TextFormField(
                  controller: curfew,
                  decoration: const InputDecoration(
                    labelText: 'Curfew (e.g. 10:00 PM)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: rules,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Other rules'),
                ),
                _h('Location (tap the map to move the pin)'),
                SizedBox(
                  height: 220,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: point,
                        initialZoom: 15,
                        onTap: (_, p) => setState(() {
                          l.lat = p.latitude;
                          l.lng = p.longitude;
                        }),
                      ),
                      children: [
                        osmTileLayer(),
                        MarkerLayer(
                          markers: [
                            const Marker(
                              point: catsuLatLng,
                              width: 36,
                              height: 36,
                              child: Icon(
                                Icons.school,
                                color: AppColors.sunrise,
                              ),
                            ),
                            Marker(
                              point: point,
                              width: 44,
                              height: 44,
                              child: const Icon(
                                Icons.location_on,
                                color: AppColors.full,
                                size: 44,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                _h('Photos'),
                for (final e in imageSections.entries) ...[
                  Row(
                    children: [
                      Text(
                        '${e.value} (${l.images[e.key]!.length})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: uploading == null
                            ? () => _addPhoto(e.key)
                            : null,
                        icon: uploading == e.key
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('Add'),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 84,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final url in l.images[e.key]!)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    url,
                                    width: 84,
                                    height: 84,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: GestureDetector(
                                    onTap: () => setState(
                                      () => l.images[e.key]!.remove(url),
                                    ),
                                    child: const CircleAvatar(
                                      radius: 11,
                                      backgroundColor: Colors.black54,
                                      child: Icon(
                                        Icons.close,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving ? null : _save,
                  child: Text(saving ? 'Saving…' : 'Save listing'),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
