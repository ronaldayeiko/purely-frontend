import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/marketplace_screens.dart';
import 'package:marketplace_app/screens/message_thread_screen.dart';
import 'package:marketplace_app/screens/make_offer_sheet.dart';
import 'package:marketplace_app/screens/sell_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/common.dart';
import 'package:marketplace_app/widgets/initials_avatar.dart';
import 'package:marketplace_app/widgets/listing_image.dart';
import 'package:marketplace_app/widgets/primary_button.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.listing});

  final Listing listing;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _page = 0;

  Future<void> _messageSeller() async {
    final navigator = Navigator.of(context);
    final repo = context.read<AppState>().repo;
    final id = await repo.openConversation(widget.listing);
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => MessageThreadScreen(
          conversationId: id,
          title: widget.listing.sellerName,
        ),
      ),
    );
  }

  void _addToCart() {
    final app = context.read<AppState>();
    if (app.inCart(widget.listing)) {
      showSnack(context, 'Already in your cart');
      return;
    }
    app.addToCart(widget.listing);
    showSnack(context, 'Added to cart');
  }

  Future<void> _call() async {
    final phone = widget.listing.sellerPhone;
    if (phone.isEmpty) {
      showSnack(context, 'This seller has not shared a phone number');
      return;
    }
    final ok = await launchUrl(
      Uri(scheme: 'tel', path: phone.replaceAll(' ', '')),
    );
    if (!ok && mounted) showSnack(context, 'Could not open the dialler');
  }

  void _share() {
    final l = widget.listing;
    Clipboard.setData(
      ClipboardData(text: '${l.title} · ${formatKsh(l.price)} · ${l.location}'),
    );
    showSnack(context, 'Listing link copied');
  }

  Future<void> _report() async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ReportListingSheet(),
    );
    if (reason == null || !mounted) return;
    await context.read<AppState>().repo.reportListing(widget.listing, reason);
    if (mounted) showSnack(context, 'Thanks. We will review this listing.');
  }

  Future<void> _toggleSaved() async {
    await context.read<AppState>().toggleSaved(widget.listing);
  }

  Future<void> _edit() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SellScreen(existing: widget.listing),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;
    final p = Palette.of(context);
    final app = context.watch<AppState>();
    final isMine = app.user?.id == l.sellerId;
    final width = MediaQuery.sizeOf(context).width;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final images = l.images.isEmpty ? const [''] : l.images;
    final saved = app.isSaved(l.id);

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: width / 1.3,
                    child: Stack(
                      children: [
                        PageView.builder(
                          itemCount: images.length,
                          onPageChanged: (i) => setState(() => _page = i),
                          itemBuilder: (_, i) =>
                              ListingImage(source: images[i]),
                        ),
                        Positioned(
                          top: topInset + 6,
                          left: 16,
                          child: CircleIconButton(
                            icon: Icons.arrow_back_ios_new,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                        ),
                        Positioned(
                          top: topInset + 6,
                          right: 16,
                          child: Row(
                            children: [
                              CircleIconButton(
                                icon: saved
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                iconColor: saved ? p.red : null,
                                onTap: _toggleSaved,
                              ),
                              const SizedBox(width: 8),
                              PopupMenuButton<String>(
                                tooltip: 'More',
                                onSelected: (v) =>
                                    v == 'share' ? _share() : _report(),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'share',
                                    child: Text('Share listing'),
                                  ),
                                  PopupMenuItem(
                                    value: 'report',
                                    child: Text('Report listing'),
                                  ),
                                ],
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? p.card
                                        : Colors.white,
                                  ),
                                  child: Icon(Icons.more_horiz, color: p.text),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (images.length > 1)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 12,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < images.length; i++)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: i == _page
                                          ? Colors.white
                                          : Colors.white54,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isMine && !l.isLive) ...[
                          _ReviewBanner(flags: l.flags),
                          const SizedBox(height: 14),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                formatKsh(l.price),
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 31,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (!isMine)
                              TextButton(
                                onPressed: () => showMakeOfferSheet(context, l),
                                child: const Text(
                                  'Make an offer',
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l.title,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${l.location} · ${l.listedAgo}',
                          style: TextStyle(color: p.muted, fontSize: 15),
                        ),
                        const SizedBox(height: 16),
                        _SellerCard(listing: l, onCall: _call),
                        const SizedBox(height: 22),
                        Text(
                          'Details',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _DetailRow(label: 'Condition', value: l.condition),
                        for (final e in l.details.entries)
                          _DetailRow(label: e.key, value: e.value),
                        const SizedBox(height: 22),
                        Text(
                          'Description',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l.description,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomInset),
            decoration: BoxDecoration(
              color: p.bg,
              border: Border(top: BorderSide(color: p.sep)),
            ),
            child: isMine
                ? PrimaryButton(label: 'Edit listing', onPressed: _edit)
                : Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          label: 'Message Seller',
                          filled: false,
                          onPressed: _messageSeller,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          label: 'Add to Cart',
                          onPressed: _addToCart,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReviewBanner extends StatelessWidget {
  const _ReviewBanner({required this.flags});

  final List<String> flags;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.flagBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'In review',
            style: TextStyle(
              color: p.flag,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            flags.isEmpty
                ? 'Buyers cannot see this listing until an admin approves it.'
                : 'Buyers cannot see this listing yet: ${flags.join(', ')}.',
            style: TextStyle(color: p.text, fontSize: 14, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _SellerCard extends StatelessWidget {
  const _SellerCard({required this.listing, required this.onCall});

  final Listing listing;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          InitialsAvatar(
            initials: listing.sellerInitials,
            size: 44,
            color: p.blue,
            textColor: Colors.white,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.sellerName,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Member since ${listing.sellerSince} · ${listing.sellerRating} rating',
                  style: TextStyle(color: p.muted, fontSize: 15),
                ),
              ],
            ),
          ),
          IconButton.filled(
            tooltip: 'Call seller',
            style: IconButton.styleFrom(
              backgroundColor: p.callBg,
              foregroundColor: p.blue,
            ),
            onPressed: onCall,
            icon: const Icon(Icons.call),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Text(label, style: TextStyle(color: p.muted, fontSize: 18)),
              const Spacer(),
              Text(value, style: TextStyle(color: p.text, fontSize: 18)),
            ],
          ),
        ),
        Divider(height: 3, thickness: 3, color: p.sep),
      ],
    );
  }
}
