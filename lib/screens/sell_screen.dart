import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/listing_live_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/listing_image.dart';
import 'package:marketplace_app/widgets/primary_button.dart';
import 'package:provider/provider.dart';

/// "New listing" form. Pass [existing] to edit a listing instead.
class SellScreen extends StatefulWidget {
  const SellScreen({super.key, this.existing});

  final Listing? existing;

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  static const _categories = ['Phones', 'Furniture', 'Vehicles', 'Fashion'];
  static const _conditions = ['New', 'Used, like new', 'Used, good'];
  static const _maxPhotos = 10;

  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _location = TextEditingController(text: 'Nairobi');
  final _description = TextEditingController();
  final List<String> _photos = [];
  String _category = _categories.first;
  String _condition = _conditions[1];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _title.text = e.title;
      _price.text = e.price.toString();
      _location.text = e.location;
      _description.text = e.description;
      _photos.addAll(e.images);
      if (_categories.contains(e.category)) _category = e.category;
      if (_conditions.contains(e.condition)) _condition = e.condition;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  ListingDraft get _draft => ListingDraft(
        title: _title.text.trim(),
        price: int.tryParse(_price.text.trim()) ?? 0,
        category: _category,
        location:
            _location.text.trim().isEmpty ? 'Nairobi' : _location.text.trim(),
        condition: _condition,
        description: _description.text.trim(),
        imagePaths: List<String>.of(_photos),
      );

  Future<void> _pickPhotos() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked.isEmpty) return;
    setState(() {
      for (final f in picked) {
        if (_photos.length < _maxPhotos) _photos.add(f.path);
      }
    });
  }

  Future<void> _submit() async {
    if (_photos.isEmpty) {
      showSnack(context, 'Add at least one photo');
      return;
    }
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final repo = context.read<AppState>().repo;
      if (repo.currentUser?.emailVerified == false) {
        final refreshed = await context.read<AppState>().refreshUser();
        if (!refreshed.emailVerified) {
          if (mounted) {
            showSnack(context, 'Verify your email before posting a listing.');
          }
          return;
        }
      }
      final existing = widget.existing;
      if (existing == null) {
        final listing = await repo.createListing(_draft);
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ListingLiveScreen(listing: listing),
          ),
        );
      } else {
        await repo.updateListing(existing, _draft);
        if (!mounted) return;
        showSnack(context, 'Listing updated');
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save listing: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final flags = _draft.flags;
    final editing = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(editing ? 'Edit listing' : 'New listing'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _photos.length; i++)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 88,
                            height: 88,
                            child: ListingImage(source: _photos[i]),
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => setState(() => _photos.removeAt(i)),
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
                  if (_photos.length < _maxPhotos)
                    InkWell(
                      onTap: _pickPhotos,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 88,
                        height: 88,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.field,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add, color: p.blue, size: 30),
                            Text(
                              '${_photos.length}/$_maxPhotos',
                              style: TextStyle(color: p.muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (context.watch<AppState>().user?.emailVerified == false)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Verify your email before posting.',
                      style:
                          TextStyle(color: p.text, fontWeight: FontWeight.w600),
                    ),
                    Wrap(
                      children: [
                        TextButton(
                          onPressed: () async {
                            try {
                              await context
                                  .read<AppState>()
                                  .repo
                                  .sendEmailVerification();
                              if (!mounted) return;
                              showSnack(
                                  this.context, 'Verification email sent.');
                            } catch (e) {
                              if (!mounted) return;
                              showSnack(this.context,
                                  'Could not send verification email: $e');
                            }
                          },
                          child: const Text('Resend email'),
                        ),
                        TextButton(
                          onPressed: () async {
                            try {
                              await context.read<AppState>().refreshUser();
                            } catch (e) {
                              if (!mounted) return;
                              showSnack(this.context,
                                  'Could not refresh account: $e');
                            }
                          },
                          child: const Text("I've verified"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  _Row(
                    label: 'Title',
                    child: TextFormField(
                      controller: _title,
                      textAlign: TextAlign.right,
                      decoration: _bare('What are you selling?'),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  _Row(
                    label: 'Price',
                    child: TextFormField(
                      controller: _price,
                      textAlign: TextAlign.right,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _bare('KSh 0'),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return (n == null || n <= 0) ? 'Enter a price' : null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  _Row(
                    label: 'Category',
                    child: DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      alignment: AlignmentDirectional.centerEnd,
                      decoration: _bare(null),
                      items: [
                        for (final c in _categories)
                          DropdownMenuItem(
                            value: c,
                            child: Text(c, textAlign: TextAlign.right),
                          ),
                      ],
                      onChanged: (v) =>
                          setState(() => _category = v ?? _category),
                    ),
                  ),
                  _Row(
                    label: 'Condition',
                    child: DropdownButtonFormField<String>(
                      initialValue: _condition,
                      isExpanded: true,
                      alignment: AlignmentDirectional.centerEnd,
                      decoration: _bare(null),
                      items: [
                        for (final c in _conditions)
                          DropdownMenuItem(
                            value: c,
                            child: Text(c, textAlign: TextAlign.right),
                          ),
                      ],
                      onChanged: (v) =>
                          setState(() => _condition = v ?? _condition),
                    ),
                  ),
                  _Row(
                    label: 'Location',
                    last: true,
                    child: TextFormField(
                      controller: _location,
                      textAlign: TextAlign.right,
                      decoration: _bare(null),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Description',
                    style: TextStyle(color: p.text, fontSize: 18),
                  ),
                  TextFormField(
                    controller: _description,
                    minLines: 3,
                    maxLines: 6,
                    decoration: _bare("Condition, age and what's included..."),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                flags.isEmpty
                    ? 'Clear photos and a fair price sell faster. Mention any marks or missing parts.'
                    : 'This listing will go to review first: ${flags.join(', ')}.',
                style: TextStyle(
                  color: flags.isEmpty ? p.muted : p.flag,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: editing ? 'Save changes' : 'Post listing',
              busy: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _bare(String? hint) => InputDecoration(
        hintText: hint,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child, this.last = false});

  final String label;
  final Widget child;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      decoration: BoxDecoration(
        border:
            last ? null : Border(bottom: BorderSide(color: p.sep, width: 3)),
      ),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: p.text, fontSize: 18)),
          const SizedBox(width: 12),
          Expanded(child: child),
        ],
      ),
    );
  }
}
