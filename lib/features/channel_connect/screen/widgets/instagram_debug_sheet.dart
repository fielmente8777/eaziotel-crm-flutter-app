// ============================================================
// INSTAGRAM SETUP & DEBUG  (web InstagramDM.jsx DebugDialog)
// Why DMs are or aren't arriving: what is connected, webhook fields,
// permissions (raw JSON from GET /api/v1/instagram/debug) and a button to
// subscribe the Pages to DMs (POST /api/v1/instagram/subscribe).
// ============================================================

import 'dart:convert';

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_error_text.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/channel_connect_service.dart';

Future<void> showInstagramDebugSheet(BuildContext context, String hid) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _DebugSheet(hid: hid),
  );
}

class _DebugSheet extends StatefulWidget {
  const _DebugSheet({required this.hid});

  final String hid;

  @override
  State<_DebugSheet> createState() => _DebugSheetState();
}

class _DebugSheetState extends State<_DebugSheet> {
  Object? _debug;
  Object? _subscribed;
  String? _error;
  bool _loading = true;
  bool _subscribing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ChannelConnectService.instagramDebug(widget.hid);
      if (mounted) setState(() => _debug = data);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _subscribe() async {
    setState(() => _subscribing = true);
    try {
      final result = await ChannelConnectService.instagramSubscribe(widget.hid);
      if (!mounted) return;
      setState(() => _subscribed = result);
      AppSnackbar.success('Pages subscribed to DMs');
      await _load();
    } catch (e) {
      AppSnackbar.error("Couldn't subscribe the Page", message: errorText(e));
    } finally {
      if (mounted) setState(() => _subscribing = false);
    }
  }

  static String _pretty(Object? v) {
    try {
      return const JsonEncoder.withIndent('  ').convert(v);
    } catch (_) {
      return '$v';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? TAppColors.darkCard : TAppColors.lightCard;
    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
    final text = isDark ? TAppColors.darkText : TAppColors.lightText;
    final sub = isDark
        ? TAppColors.darkSecondaryText
        : TAppColors.lightSecondaryText;
    final codeBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF4F5F9);

    Widget code(String value) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: codeBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: SelectableText(
        value,
        style: TextStyle(color: text, fontSize: 11.5, fontFamily: 'monospace'),
      ),
    );

    const steps = [
      'Meta App Dashboard → Webhooks → Instagram: callback URL '
          '{BACKEND_URL}/api/v1/instagram/webhook, subscribe to messages, '
          'message_reactions, messaging_seen.',
      'Connect Facebook again so the instagram_manage_messages permission is '
          'granted (check canMessage below).',
      'Tap "Subscribe Pages to DMs" (keeps your lead ads subscription).',
      'Instagram app → Settings → Messages → Connected tools → Allow access '
          'to messages must be on.',
    ];

    return DraggableScrollableSheet(
      initialChildSize: .8,
      minChildSize: .4,
      maxChildSize: .95,
      expand: false,
      builder: (context, scroll) => Container(
        decoration: BoxDecoration(
          color: card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Instagram setup & debug',
                          style: TextStyle(
                            color: text,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Check why DMs are or aren't arriving.",
                          style: TextStyle(color: sub, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.close_rounded,
                    color: sub,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${i + 1}.',
                            style: TextStyle(
                              color: text,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              steps[i],
                              style: TextStyle(
                                color: text,
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (_subscribed != null) ...[
                    code(_pretty(_subscribed)),
                    const SizedBox(height: 10),
                  ],
                  if (_error != null)
                    Text(
                      "Couldn't load the debug info. $_error",
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 13,
                      ),
                    )
                  else if (_loading && _debug == null)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    code(_pretty(_debug)),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                12 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Row(
                children: [
                  AppIconButton(
                    icon: Icons.copy_rounded,
                    tooltip: 'Copy',
                    color: sub,
                    onPressed: _debug == null
                        ? null
                        : () {
                            Clipboard.setData(
                              ClipboardData(text: _pretty(_debug)),
                            );
                            AppSnackbar.success('Copied');
                          },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppButton(
                      label: 'Refresh',
                      variant: AppButtonVariant.secondary,
                      loading: _loading && _debug != null,
                      onPressed: _loading ? null : _load,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: 'Subscribe Pages to DMs',
                      loading: _subscribing,
                      onPressed: _subscribing ? null : _subscribe,
                    ),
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
