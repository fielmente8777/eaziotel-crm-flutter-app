// ============================================================
// PAYMENT GATEWAY SCREEN (drawer > Setup; web PaymentGateway.jsx)
//
//   Razorpay [Connect] | PhonePe, Paytm: Coming soon
//   Razorpay payments  : search by order / payment id, payment cards,
//                        Previous / Page n / Next
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controller/payment_gateway_controller.dart';
import '../models/razorpay_payment.dart';
import '../services/payment_gateway_service.dart';
import 'widgets/gateway_keys_sheet.dart';

class PaymentGatewayScreen extends StatefulWidget {
  const PaymentGatewayScreen({super.key});

  @override
  State<PaymentGatewayScreen> createState() => _PaymentGatewayScreenState();
}

class _PaymentGatewayScreenState extends State<PaymentGatewayScreen> {
  final PaymentGatewayController c = Get.put(PaymentGatewayController());
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    Get.delete<PaymentGatewayController>();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    c.clearSearch();
  }

  void _runSearch(PaymentSearchType type) {
    FocusScope.of(context).unfocus();
    c.search(type);
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Gateway')),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: c.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Connect a gateway to accept online payments, and review what '
                'has been paid.',
                style: TextStyle(color: p.subText, fontSize: 13),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(index: 0, child: _gateways(p)),
              const SizedBox(height: 14),
              FadeSlideIn(index: 1, child: _searchCard(p)),
              const SizedBox(height: 12),
              Obx(() => FadeSwitch(child: _payments(p))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gateways(LeadsPalette p) {
    Widget divider() => Divider(height: 1, color: p.border);

    return Container(
      decoration: p.softCard,
      child: Column(
        children: [
          _GatewayRow(
            name: 'Razorpay',
            color: const Color(0xFF3395FF),
            onConnect: () => showGatewayKeysSheet(
              context,
              controller: c,
              type: 'Razorpay',
              name: 'Razorpay',
            ),
          ),
          divider(),
          const _GatewayRow(name: 'PhonePe', color: Color(0xFF5F259F)),
          divider(),
          const _GatewayRow(name: 'Paytm', color: Color(0xFF00BAF2)),
        ],
      ),
    );
  }

  Widget _searchCard(LeadsPalette p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: p.softCard,
      child: Obx(() {
        final searching = c.searching;
        final hasText = c.searchText.value.trim().isNotEmpty;
        final type = c.searchType.value == PaymentSearchType.order
            ? 'order'
            : 'payment';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('RAZORPAY PAYMENTS', style: p.sectionTitle),
            const SizedBox(height: 4),
            Text(
              searching
                  ? 'Result for $type ID ${c.searchedId.value}'
                  : 'Find one payment by its order ID or payment ID.',
              style: TextStyle(color: p.subText, fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _search,
              onChanged: (v) => c.searchText.value = v,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              style: TextStyle(color: p.text, fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: p.inner,
                hintText: 'Order or payment ID',
                hintStyle: TextStyle(color: p.subText, fontSize: 13),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 19,
                  color: p.subText,
                ),
                contentPadding: const EdgeInsets.all(14),
                border: _border(p.border),
                enabledBorder: _border(p.border),
                focusedBorder: _border(p.primary),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Order',
                    icon: Icons.search_rounded,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.small,
                    expand: true,
                    onPressed: hasText
                        ? () => _runSearch(PaymentSearchType.order)
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: 'Payment',
                    icon: Icons.search_rounded,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.small,
                    expand: true,
                    onPressed: hasText
                        ? () => _runSearch(PaymentSearchType.payment)
                        : null,
                  ),
                ),
                if (searching) ...[
                  const SizedBox(width: 8),
                  AppButton(
                    label: 'Clear',
                    icon: Icons.close_rounded,
                    variant: AppButtonVariant.text,
                    size: AppButtonSize.small,
                    onPressed: _clearSearch,
                  ),
                ],
              ],
            ),
          ],
        );
      }),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );

  Widget _payments(LeadsPalette p) {
    if (c.isLoading.value) {
      return Column(
        key: const ValueKey('loading'),
        children: List.generate(
          3,
          (_) => Container(
            height: 118,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: p.inner,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      );
    }

    if (c.hasError.value) {
      return _Message(
        key: const ValueKey('error'),
        text: 'Could not load the payments.',
        action: AppButton(
          label: 'Try again',
          icon: Icons.refresh_rounded,
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.small,
          onPressed: c.load,
        ),
      );
    }

    final payments = c.payments;
    return Column(
      key: ValueKey('list-${c.searchedId.value}-${c.skip.value}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (payments.isEmpty)
          _Message(
            text: c.searching
                ? 'No payment found for that ID.'
                : 'No payments found. Connect Razorpay to see payments here.',
          )
        else
          for (final payment in payments) _PaymentCard(payment: payment),
        if (!c.searching && (c.skip.value > 0 || payments.isNotEmpty))
          _pager(p),
      ],
    );
  }

  Widget _pager(LeadsPalette p) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          AppButton(
            label: 'Previous',
            icon: Icons.chevron_left_rounded,
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.small,
            onPressed: c.hasPrevious ? c.previousPage : null,
          ),
          Expanded(
            child: Text(
              'Page ${c.page}',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.subText, fontSize: 13),
            ),
          ),
          AppButton(
            label: 'Next',
            variant: AppButtonVariant.secondary,
            size: AppButtonSize.small,
            onPressed: c.hasNext ? c.nextPage : null,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PARTS
// ============================================================

/// No onConnect = "Coming soon"
class _GatewayRow extends StatelessWidget {
  const _GatewayRow({required this.name, required this.color, this.onConnect});

  final String name;
  final Color color;
  final VoidCallback? onConnect;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.tint(color),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              name[0],
              style: TextStyle(
                color: p.onTint(color),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                color: p.text,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onConnect != null)
            AppButton(
              label: 'Connect',
              size: AppButtonSize.small,
              onPressed: onConnect,
            )
          else
            Text(
              'Coming soon',
              style: TextStyle(
                color: p.subText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment});

  final RazorpayPayment payment;

  Color get _toneColor => switch (payment.tone) {
    PaymentTone.success => TAppColors.success,
    PaymentTone.info => TAppColors.info,
    PaymentTone.warning => TAppColors.warning,
    PaymentTone.error => TAppColors.error,
    PaymentTone.neutral => const Color(0xFF64748B),
  };

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final color = _toneColor;
    final method = [
      payment.method.toUpperCase(),
      payment.vpa,
    ].where((e) => e.isNotEmpty).join(' · ');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: p.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  payment.amountLabel,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: p.tint(color),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  payment.statusLabel,
                  style: TextStyle(
                    color: p.onTint(color),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            payment.dateLabel,
            style: TextStyle(color: p.subText, fontSize: 12),
          ),
          if (payment.email.isNotEmpty || payment.contact.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                payment.contact,
                payment.email,
              ].where((e) => e.isNotEmpty).join(' · '),
              style: TextStyle(color: p.text, fontSize: 13),
            ),
          ],
          if (method.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(method, style: TextStyle(color: p.subText, fontSize: 12)),
          ],
          if (payment.orderId.isNotEmpty) ...[
            const SizedBox(height: 6),
            _IdRow(label: 'Order ID', value: payment.orderId),
          ],
          if (payment.id.isNotEmpty)
            _IdRow(label: 'Payment ID', value: payment.id),
        ],
      ),
    );
  }
}

/// Label + id + copy
class _IdRow extends StatelessWidget {
  const _IdRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Row(
      children: [
        Expanded(
          child: Text(
            '$label  $value',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.subText,
              fontSize: 11.5,
              fontFamily: 'monospace',
            ),
          ),
        ),
        AppIconButton(
          icon: Icons.copy_rounded,
          tooltip: 'Copy $label',
          size: 34,
          color: p.subText,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: value));
            AppSnackbar.info('Copied');
          },
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({super.key, required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.subText, fontSize: 13.5),
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}
