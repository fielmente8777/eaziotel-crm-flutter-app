// ============================================================
// ADD CREDITS SHEET  (web: WhatsAppCredits/AddCreditsModal.jsx)
//
//   presets ₹500 / ₹1,000 / ₹2,000 / ₹5,000 (default ₹1,000)
//   or enter an amount (min ₹1)
//   summary : balance after recharge, ≈ marketing messages,
//             ≈ paid service messages (amount / rate)
//   Pay ₹X  -> controller.addCredits (Razorpay); the sheet closes first
//
// Motion (skills/skills): preset fill 150 ms kEaseOut, press scale,
// selection haptic; summary numbers are plain (they change on every key).
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/whatsapp_credits_controller.dart';
import 'credits_format.dart';

const _green = Color(0xFF16A34A);
const _presets = [500, 1000, 2000, 5000];
const _defaultAmount = 1000;

Future<void> showAddCreditsSheet(
  BuildContext context,
  WhatsappCreditsController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddCreditsSheet(controller: controller),
  );
}

class _AddCreditsSheet extends StatefulWidget {
  const _AddCreditsSheet({required this.controller});

  final WhatsappCreditsController controller;

  @override
  State<_AddCreditsSheet> createState() => _AddCreditsSheetState();
}

class _AddCreditsSheetState extends State<_AddCreditsSheet> {
  final _field = TextEditingController(text: '$_defaultAmount');

  double get _amount => double.tryParse(_field.text.trim()) ?? 0;
  bool get _valid => _amount >= 1;

  @override
  void initState() {
    super.initState();
    _field.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _pickPreset(int value) {
    HapticFeedback.selectionClick();
    _field.text = '$value';
    _field.selection = TextSelection.collapsed(offset: _field.text.length);
  }

  void _pay() {
    if (!_valid) return;
    final amount = _amount;
    Navigator.pop(context);
    widget.controller.addCredits(amount);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final billing = widget.controller.billing.value;
    final balance = billing?.balance ?? 0;

    int messagesFor(double rate) => rate > 0 ? (_amount / rate).floor() : 0;

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            18 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---------- header ----------
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add credits',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Credits pay for the WhatsApp messages you send.',
                          style: TextStyle(color: p.subText, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    variant: AppIconButtonVariant.tonal,
                    color: p.subText,
                    size: 38,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // ---------- presets ----------
              Row(
                children: [
                  for (final (i, value) in _presets.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _Preset(
                        label: '₹${formatCount(value)}',
                        selected: _amount == value,
                        onTap: () => _pickPreset(value),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),

              // ---------- own amount ----------
              TextField(
                controller: _field,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: TextStyle(
                  color: p.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: 'Or enter an amount (₹)',
                  labelStyle: TextStyle(color: p.subText, fontSize: 13),
                  prefixText: '₹ ',
                  prefixStyle: TextStyle(color: p.subText, fontSize: 16),
                  errorText: _valid ? null : 'The minimum recharge is ₹1',
                  filled: true,
                  fillColor: p.inner,
                  border: border(p.border),
                  enabledBorder: border(p.border),
                  focusedBorder: border(_green, 1.5),
                ),
              ),
              const SizedBox(height: 14),

              // ---------- summary ----------
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.inner,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Balance after recharge',
                      value: formatMoney(balance + _amount),
                      strong: true,
                    ),
                    const SizedBox(height: 8),
                    _SummaryRow(
                      label: '≈ Marketing messages',
                      value: formatCount(
                        messagesFor(billing?.marketingRate ?? 0),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SummaryRow(
                      label: '≈ Paid service messages',
                      value: formatCount(
                        messagesFor(billing?.serviceRate ?? 0),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Obx(
                () => AppButton(
                  label: 'Pay ${formatMoney(_valid ? _amount : 0)}',
                  icon: Icons.lock_rounded,
                  size: AppButtonSize.large,
                  color: _green,
                  expand: true,
                  loading: widget.controller.isPaying.value,
                  onPressed: _valid ? _pay : null,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Secure payment by Razorpay',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.subText, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preset extends StatelessWidget {
  const _Preset({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: kEaseOut,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? _green : p.inner,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? _green : p.border),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : p.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: p.subText, fontSize: 13)),
        ),
        Text(
          value,
          style: TextStyle(
            color: p.text,
            fontSize: strong ? 15 : 13.5,
            fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
