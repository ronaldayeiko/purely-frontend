import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/marketplace_screens.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/listing_image.dart';
import 'package:marketplace_app/widgets/primary_button.dart';
import 'package:provider/provider.dart';

/// Cart with an order summary. Checkout creates an order; payment happens in person.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Future<void> _checkout(BuildContext context) async {
    final app = context.read<AppState>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final ok = await navigator.push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MpesaPromptScreen(
          amount: app.cartTotal,
          itemTitle: app.cart.length == 1
              ? app.cart.first.title
              : '${app.cart.length} items',
        ),
      ),
    );
    if (ok != true) return;

    try {
      final order = await app.repo.placeOrder(List<Listing>.of(app.cart));
      app.clearCart();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Order placed'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PaymentReceivedScreen(
            order: order,
            itemTitle: order.items.first.title,
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not place order: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final p = Palette.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: app.cart.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_bag_outlined, size: 48, color: p.muted),
                  const SizedBox(height: 12),
                  Text(
                    'Your cart is empty',
                    style: TextStyle(color: p.muted, fontSize: 17),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final l in app.cart)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 72,
                            height: 72,
                            child: ListingImage(source: l.cover),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.title,
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                l.district,
                                style: TextStyle(color: p.muted, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatKsh(l.price),
                                style: TextStyle(
                                  color: p.text,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline, color: p.red),
                          onPressed: () => app.removeFromCart(l),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _SummaryRow(
                        label: 'Items (${app.cart.length})',
                        value: formatKsh(app.cartTotal),
                      ),
                      const SizedBox(height: 10),
                      const _SummaryRow(
                        label: 'Delivery',
                        value: 'Arranged with seller',
                        muted: true,
                      ),
                      Divider(height: 28, color: p.sep),
                      _SummaryRow(
                        label: 'Total',
                        value: formatKsh(app.cartTotal),
                        bold: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Checkout',
                  onPressed: () => _checkout(context),
                ),
              ],
            ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.muted = false,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool muted;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final style = TextStyle(
      color: muted ? p.muted : p.text,
      fontSize: bold ? 18 : 16,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
    );
    return Row(
      children: [
        Text(label, style: style),
        const Spacer(),
        Text(value, style: style),
      ],
    );
  }
}
