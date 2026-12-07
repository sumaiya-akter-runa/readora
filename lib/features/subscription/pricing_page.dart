import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/animated_gradient_box.dart';
import '../../data/services/payment_service.dart';
import '../auth/login_page.dart';

/// Pricing + subscribe. DEMO: tapping Subscribe activates premium on this
/// phone without taking any payment. Pops with `true` when premium is active.
class PricingPage extends StatefulWidget {
  const PricingPage({super.key});

  @override
  State<PricingPage> createState() => _PricingPageState();
}

class _PricingPageState extends State<PricingPage> {
  bool _yearly = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    appAuth.refreshSubscription(); // pick up a payment confirmed meanwhile
  }

  Future<bool> _needLogin() async {
    if (appAuth.isLoggedIn) return true;
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    return ok == true && mounted;
  }

  void _done() {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr('subscribed'))));
    Navigator.pop(context, true);
  }

  Future<void> _check() async {
    if (!await _needLogin()) return;
    setState(() => _busy = true);
    await appAuth.refreshSubscription();
    if (!mounted) return;
    setState(() => _busy = false);
    if (appAuth.isPremium) {
      _done();
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('sub_status_none'))));
    }
  }

  Future<void> _subscribe() async {
    if (!await _needLogin()) return;
    setState(() => _busy = true);
    try {
      final ok = await PaymentService.instance.purchase(yearly: _yearly);
      if (!mounted) return;
      if (ok) _done();
    } on PaymentNotReadyException {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.tr('pay_soon_title')),
          content: Text(ctx.tr('pay_soon_msg')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('sub_ok')),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('net_other_msg'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final benefits = ['benefit1', 'benefit2', 'benefit3', 'benefit4'];

    return Scaffold(
      body: ListenableBuilder(
        listenable: appAuth,
        builder: (context, _) {
          final until = appAuth.premiumUntil;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: AnimatedGradientBox(
                      borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(32)),
                      padding: EdgeInsets.fromLTRB(24, top + 40, 24, 32),
                      child: Column(
                        children: [
                          const Icon(Icons.workspace_premium,
                              size: 56, color: AppColors.goldLight),
                          const SizedBox(height: 10),
                          Text(
                            context.tr('go_premium'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.tr('pricing_sub'),
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: top + 4,
                    left: 4,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final b in benefits)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                color: AppColors.success, size: 22),
                            const SizedBox(width: 12),
                            Expanded(child: Text(context.tr(b))),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (appAuth.isPremium && until != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.success.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified,
                                color: AppColors.success),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${context.tr('premium_active')}\n${context.tr('valid_until')}: ${context.digits(until.day)}/${context.digits(until.month)}/${context.digits(until.year)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      Row(
                        children: [
                          Expanded(
                            child: _PlanCard(
                              title: context.tr('monthly'),
                              price: context.tr('price_monthly'),
                              unit: context.tr('per_month'),
                              selected: !_yearly,
                              onTap: () => setState(() => _yearly = false),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _PlanCard(
                              title: context.tr('yearly'),
                              price: context.tr('price_yearly'),
                              unit: context.tr('per_year'),
                              badge:
                                  '${context.tr('best_value')} • ${context.tr('save_pct')}',
                              selected: _yearly,
                              onTap: () => setState(() => _yearly = true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      GestureDetector(
                        onTap: _busy ? null : _subscribe,
                        child: AnimatedGradientBox(
                          colors: AppColors.goldGradient,
                          borderRadius: BorderRadius.circular(14),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: _busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: AppColors.deepIndigo,
                                    ),
                                  )
                                : Text(
                                    context.tr('subscribe_now'),
                                    style: const TextStyle(
                                      color: AppColors.deepIndigo,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      if (!appAuth.useServer) ...[
                        // demo mode only: with a real backend these claims would be untrue
                        const SizedBox(height: 18),
                        Text(
                          context.tr('pay_with'),
                          style: TextStyle(color: context.muted, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: const [
                            _PayChip('bKash'),
                            _PayChip('Nagad'),
                            _PayChip('Card'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          context.tr('demo_note'),
                          style: TextStyle(
                              color: context.muted, fontSize: 12, height: 1.5),
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton.icon(
                            onPressed: _busy ? null : _check,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: Text(context.tr('sub_check')),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.unit,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String price;
  final String unit;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(minHeight: 128),
        decoration: BoxDecoration(
          color: context.cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.violet : context.hairline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: context.muted)),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 2),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(unit,
                      style: TextStyle(color: context.muted, fontSize: 12)),
                ),
              ],
            ),
            if (badge != null) ...[
              const SizedBox(height: 8),
              Text(
                badge!,
                style: const TextStyle(
                  color: AppColors.premiumGold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PayChip extends StatelessWidget {
  const _PayChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      visualDensity: VisualDensity.compact,
    );
  }
}
