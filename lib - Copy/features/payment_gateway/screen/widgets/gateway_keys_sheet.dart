// ============================================================
// CONNECT GATEWAY SHEET (web GatewayKeysDialog.jsx)
// API key + secret key. The keys live only in this sheet's fields.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/features/leads/screen/widgets/lead_form_parts.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controller/payment_gateway_controller.dart';

const _keyMaxLength = 60;

Future<void> showGatewayKeysSheet(
  BuildContext context, {
  required PaymentGatewayController controller,
  required String type,
  required String name,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    showDragHandle: false,
    useSafeArea: true,
    builder: (_) =>
        _GatewayKeysSheet(controller: controller, type: type, name: name),
  );
}

class _GatewayKeysSheet extends StatefulWidget {
  const _GatewayKeysSheet({
    required this.controller,
    required this.type,
    required this.name,
  });

  final PaymentGatewayController controller;
  final String type;
  final String name;

  @override
  State<_GatewayKeysSheet> createState() => _GatewayKeysSheetState();
}

class _GatewayKeysSheetState extends State<_GatewayKeysSheet> {
  final _apiKey = TextEditingController();
  final _secretKey = TextEditingController();
  bool _saving = false;
  bool _showSecret = false;

  @override
  void dispose() {
    _apiKey.dispose();
    _secretKey.dispose();
    super.dispose();
  }

  bool get _ready =>
      _apiKey.text.trim().isNotEmpty && _secretKey.text.trim().isNotEmpty;

  Future<void> _connect() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final ok = await widget.controller.connect(
      type: widget.type,
      name: widget.name,
      apiKey: _apiKey.text.trim(),
      secretKey: _secretKey.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.mediumImpact();
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  Widget _field(
    LeadsPalette p, {
    required String label,
    required String hint,
    required TextEditingController controller,
    bool secret = false,
    bool autofocus = false,
  }) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c),
    );

    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: secret && !_showSecret,
      autocorrect: false,
      enableSuggestions: false,
      maxLength: _keyMaxLength,
      onChanged: (_) => setState(() {}),
      style: TextStyle(color: p.text, fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: p.inner,
        counterText: '',
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: p.subText, fontSize: 13),
        hintStyle: TextStyle(color: p.subText, fontSize: 13),
        contentPadding: const EdgeInsets.all(14),
        border: border(p.border),
        enabledBorder: border(p.border),
        focusedBorder: border(p.primary),
        suffixIcon: !secret
            ? null
            : AppIconButton(
                icon: _showSecret
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                tooltip: _showSecret ? 'Hide secret key' : 'Show secret key',
                size: 36,
                color: p.subText,
                onPressed: () => setState(() => _showSecret = !_showSecret),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = LeadsPalette(context);
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LeadSheetHeader(
              icon: Icons.credit_card_rounded,
              overline: 'PAYMENT GATEWAY',
              title: 'Connect ${widget.name}',
              onClose: _saving ? null : () => Navigator.pop(context),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + media.padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Paste the API keys from your gateway dashboard.',
                    style: TextStyle(color: p.subText, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  _field(
                    p,
                    label: 'API key',
                    hint: 'rzp_live_...',
                    controller: _apiKey,
                    autofocus: true,
                  ),
                  const SizedBox(height: 10),
                  _field(
                    p,
                    label: 'Secret key',
                    hint: 'Secret key',
                    controller: _secretKey,
                    secret: true,
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Connect',
                    expand: true,
                    loading: _saving,
                    onPressed: _ready ? _connect : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
