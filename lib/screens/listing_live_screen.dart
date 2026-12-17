import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/product_detail_screen.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/listing_image.dart';
import 'package:marketplace_app/widgets/primary_button.dart';

/// Success screen after posting (the design's "Your listing is live").
class ListingLiveScreen extends StatelessWidget {
  const ListingLiveScreen({super.key, required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final live = listing.isLive;
    final tone = live ? p.green : p.flag;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(shape: BoxShape.circle, color: tone),
                child: Icon(
                  live ? Icons.check : Icons.hourglass_top,
                  size: 96,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 34),
              Text(
                live ? 'Your listing is live' : 'Sent for review',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.text,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                live
                    ? "It's now visible to buyers near ${listing.district}. We'll tell you when someone makes an offer."
                    : "An admin will check a few details first. We'll let you know as soon as it's approved.",
                textAlign: TextAlign.center,
                style: TextStyle(color: p.muted, fontSize: 17, height: 1.35),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 76,
                        height: 76,
                        child: ListingImage(source: listing.cover),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            listing.title,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${formatKsh(listing.price)} · ${listing.district}',
                            style: TextStyle(color: p.muted, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            live ? 'Status: Live' : 'Status: In review',
                            style: TextStyle(
                              color: tone,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'View listing',
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => ProductDetailScreen(listing: listing),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Share listing',
                filled: false,
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(
                      text: '${listing.title} · ${formatKsh(listing.price)}',
                    ),
                  );
                  showSnack(context, 'Listing link copied');
                },
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text(
                  'Back to home',
                  style: TextStyle(fontSize: 17),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
