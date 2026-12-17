import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/listing_image.dart';
import 'package:marketplace_app/widgets/primary_button.dart';
import 'package:provider/provider.dart';

/// Bottom sheet from the design: pick one of three offers, add a note, send through chat.
Future<void> showMakeOfferSheet(BuildContext context, Listing listing) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _OfferSheet(listing: listing),
  );
}

/// Three offer steps around 90% of the asking price, as in the prototype.
List<int> offerSteps(int asking) {
  final step = asking > 20000 ? 2000 : 500;
  final centre = ((asking * 0.9) / step).round() * step;
  return [centre - step, centre, centre + step];
}

class _OfferSheet extends StatefulWidget {
  const _OfferSheet({required this.listing});

  final Listing listing;

  @override
  State<_OfferSheet> createState() => _OfferSheetState();
}

class _OfferSheetState extends State<_OfferSheet> {
  late final List<int> _steps = offerSteps(widget.listing.price);
  late int _amount = _steps[1];
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = context.read<AppState>().repo;
    try {
      final id = await repo.openConversation(widget.listing);
      await repo.sendOffer(id, _amount, _note.text.trim());
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('Offer sent to ${widget.listing.sellerName}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) showSnack(context, 'Could not send offer: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final l = widget.listing;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pct = ((l.price - _amount).abs() / l.price * 100).floor();
    final pctText = _amount < l.price
        ? "That's $pct% below the asking price"
        : (_amount > l.price
              ? "That's $pct% above the asking price"
              : "That's the asking price");

    return Container(
      margin: const EdgeInsets.only(top: 60),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          18 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: p.sep,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Make an offer',
              style: TextStyle(
                color: p.text,
                fontSize: 25,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: ListingImage(source: l.cover),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.title,
                        style: TextStyle(
                          color: p.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Asking ${formatKsh(l.price)}',
                        style: TextStyle(color: p.muted, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              formatKsh(_amount),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: p.text,
                fontSize: 46,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              pctText,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted, fontSize: 16),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                for (final s in _steps)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _amount = s),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: s == _amount ? p.chipOn : Colors.transparent,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(
                          'KSh ${(s / 1000).toString().replaceAll('.0', '')}k',
                          style: TextStyle(
                            color: s == _amount ? p.chipOnText : p.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              decoration: InputDecoration(
                hintText: 'Add a message (optional)',
                fillColor: dark ? Colors.transparent : p.field,
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(label: 'Send offer', busy: _busy, onPressed: _send),
            const SizedBox(height: 12),
            Text(
              'Offers go through chat. Meet in a public place and check the item before you pay.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted, fontSize: 14, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}
