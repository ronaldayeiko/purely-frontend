import 'dart:async';

import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/app_snack.dart';
import 'package:marketplace_app/widgets/initials_avatar.dart';
import 'package:marketplace_app/widgets/primary_button.dart';
import 'package:provider/provider.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Help')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Search help articles',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: p.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final topic in const [
            'Buying safely',
            'Selling and listings',
            'Payments and refunds',
            'Orders and delivery',
            'Account and privacy',
          ])
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(topic),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SupportTicketScreen(category: topic),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Still need help?',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Open a ticket and we reply within 24 hours. No direct messages.',
                  style: TextStyle(color: p.muted),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Open a ticket',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SupportTicketScreen(),
                    ),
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

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 28),
          Icon(Icons.warning_amber_rounded, size: 54, color: p.red),
          const SizedBox(height: 18),
          Text(
            'Delete your account?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This removes your profile and saved items. It cannot be undone.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.muted, fontSize: 16),
          ),
          const SizedBox(height: 24),
          for (final text in const [
            'Active listings are taken down',
            'Your orders stay in your history',
            'Wallet balance is paid out first',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Icon(Icons.circle, size: 7, color: p.text),
                  const SizedBox(width: 10),
                  Expanded(child: Text(text)),
                ],
              ),
            ),
          const SizedBox(height: 18),
          CheckboxListTile(
            value: _confirmed,
            onChanged: (v) => setState(() => _confirmed = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('I understand this cannot be undone'),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Delete my account',
            onPressed: _confirmed
                ? () {
                    showSnack(
                      context,
                      'Account deletion requires support confirmation.',
                    );
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

class OfflineContent extends StatelessWidget {
  const OfflineContent({super.key, required this.onRetry, this.onSaved});

  final VoidCallback onRetry;
  final VoidCallback? onSaved;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off_outlined, size: 72, color: p.muted),
          const SizedBox(height: 18),
          Text(
            "You're offline",
            style: TextStyle(
              color: p.text,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check your connection. Your items and orders are still here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.muted, fontSize: 16),
          ),
          const SizedBox(height: 24),
          PrimaryButton(label: 'Try again', onPressed: onRetry),
          if (onSaved != null)
            TextButton(
                onPressed: onSaved, child: const Text('Go to saved items')),
        ],
      ),
    );
  }
}

class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key, required this.onRetry, this.onSaved});

  final VoidCallback onRetry;
  final VoidCallback? onSaved;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: OfflineContent(onRetry: onRetry, onSaved: onSaved),
      );
}

class NoResultsContent extends StatelessWidget {
  const NoResultsContent({
    super.key,
    required this.query,
    required this.onBrowse,
  });

  final String query;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_outlined, size: 72, color: p.muted),
          const SizedBox(height: 16),
          Text(
            'No results for "$query"',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check the spelling or try a broader word.',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.muted),
          ),
          const SizedBox(height: 20),
          PrimaryButton(label: 'Browse categories', onPressed: onBrowse),
        ],
      ),
    );
  }
}

class ReportListingSheet extends StatelessWidget {
  const ReportListingSheet({super.key});

  static const reasons = [
    'Scam or fraud',
    'Prohibited item',
    'Misleading photos',
    'Wrong price',
    'Something else',
  ];

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Report listing',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                "Tell us what's wrong with this listing.",
                style: TextStyle(color: Palette.of(context).muted),
              ),
              const SizedBox(height: 12),
              for (final reason in reasons)
                ListTile(
                  title: Text(reason),
                  onTap: () => Navigator.of(context).pop(reason),
                ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: 'Submit report',
                onPressed: () => Navigator.of(context).pop(reasons.first),
              ),
            ],
          ),
        ),
      );
}

class MpesaPromptScreen extends StatefulWidget {
  const MpesaPromptScreen({
    super.key,
    required this.amount,
    required this.itemTitle,
  });

  final int amount;
  final String itemTitle;

  @override
  State<MpesaPromptScreen> createState() => _MpesaPromptScreenState();
}

class _MpesaPromptScreenState extends State<MpesaPromptScreen> {
  bool _busy = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _confirm() {
    setState(() => _busy = true);
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 24),
            Text(
              'Check your phone',
              style: TextStyle(
                color: p.text,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your M-PESA PIN to pay ${formatKsh(widget.amount)} for ${widget.itemTitle}.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted, fontSize: 16),
            ),
            const SizedBox(height: 28),
            Container(
              width: 180,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: p.greenBg,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                children: [
                  Text(
                    'M-PESA',
                    style: TextStyle(
                      color: p.green,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('••••'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _busy ? 'Waiting for confirmation...' : 'Confirm on your phone',
              style: TextStyle(color: p.text, fontSize: 17),
            ),
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: _busy ? null : 0.35,
              backgroundColor: p.sep,
            ),
            const Spacer(),
            PrimaryButton(
              label: _busy ? 'Waiting...' : 'Confirm payment',
              busy: _busy,
              onPressed: _confirm,
            ),
          ],
        ),
      ),
    );
  }
}

class PaymentReceivedScreen extends StatelessWidget {
  const PaymentReceivedScreen({
    super.key,
    required this.order,
    required this.itemTitle,
  });

  final Order order;
  final String itemTitle;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 54,
              backgroundColor: p.green,
              child: const Icon(Icons.check, color: Colors.white, size: 58),
            ),
            const SizedBox(height: 22),
            Text(
              'Payment received',
              style: TextStyle(
                color: p.text,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Order #${order.id.length > 6 ? order.id.substring(order.id.length - 6) : order.id} is confirmed. Arrange pickup with the seller.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      itemTitle,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(formatKsh(order.total)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'View order',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminUserDetailScreen extends StatefulWidget {
  const AdminUserDetailScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<AdminUserDetailScreen> createState() => _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  late AppUser _user = widget.user;

  Future<void> _setStatus(UserStatus status) async {
    await context.read<AppState>().repo.setUserStatus(_user.id, status);
    if (!mounted) return;
    setState(() => _user = _user.copyWith(status: status));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final status = switch (_user.status) {
      UserStatus.verified => ('Verified', p.green),
      UserStatus.flagged => ('Flagged', p.flag),
      UserStatus.suspended => ('Suspended', p.red),
    };
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              InitialsAvatar(
                initials: _user.initials,
                size: 66,
                color: p.avatarTints.first,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _user.name,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Joined ${monthYear(_user.joinedAt)}',
                      style: TextStyle(color: p.muted),
                    ),
                  ],
                ),
              ),
              Text(status.$1, style: TextStyle(color: status.$2)),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                _AdminStat('22', 'Listings'),
                _AdminStat('14', 'Sales'),
                _AdminStat('2', 'Reports'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Verify seller',
            onPressed: () => _setStatus(UserStatus.verified),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => _setStatus(UserStatus.flagged),
            child: const Text('Clear flag'),
          ),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: p.red),
            onPressed: () => _setStatus(UserStatus.suspended),
            child: const Text('Suspend account'),
          ),
        ],
      ),
    );
  }
}

class _AdminStat extends StatelessWidget {
  const _AdminStat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            Text(label),
          ],
        ),
      );
}

class SupportTicketScreen extends StatefulWidget {
  const SupportTicketScreen({super.key, this.category});

  final String? category;

  @override
  State<SupportTicketScreen> createState() => _SupportTicketScreenState();
}

class _SupportTicketScreenState extends State<SupportTicketScreen> {
  late final _category = TextEditingController(
    text: widget.category ?? 'Item not as described',
  );
  final _order = TextEditingController(text: 'KE-20417');
  final _description = TextEditingController();

  @override
  void dispose() {
    _category.dispose();
    _order.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    if (_description.text.trim().isEmpty) {
      showSnack(context, 'Describe the problem before submitting.');
      return;
    }
    showSnack(context, 'Ticket submitted. We reply within 24 hours.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            leading: const BackButton(), title: const Text('Support ticket')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Disputes and questions go here, not to the seller.',
              style: TextStyle(color: Palette.of(context).muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _category,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _order,
              decoration: const InputDecoration(labelText: 'Order number'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              minLines: 5,
              maxLines: 7,
              decoration: const InputDecoration(
                labelText: 'Describe the problem',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Submit ticket', onPressed: _submit),
          ],
        ),
      );
}

class RiskFlagsScreen extends StatelessWidget {
  const RiskFlagsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    const flags = [
      (
        'High',
        'Repeated unpaid cancellations',
        '5 cancellation orders in 7 days'
      ),
      (
        'Medium',
        'External contact in order note',
        'Phone number pasted in order note'
      ),
      (
        'Medium',
        'Off-platform payment request',
        'Asked buyer to pay via WhatsApp'
      ),
    ];
    return Scaffold(
      appBar:
          AppBar(leading: const BackButton(), title: const Text('Risk flags')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final flag in flags)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    flag.$1,
                    style: TextStyle(
                      color: flag.$1 == 'High' ? p.red : p.flag,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    flag.$2,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(flag.$3, style: TextStyle(color: p.muted)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {},
                          child: const Text('Clear flag'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: p.red),
                          onPressed: () {},
                          child: const Text('Suspend account'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
