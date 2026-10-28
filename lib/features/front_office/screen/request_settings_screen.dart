import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/constants/api_endpoints.dart';
import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:eazotel/features/dashboard_screen/controllers/headerLocationController.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'widgets/fo_common.dart';

/// Request settings: QR code for the hotel's guest request (GRM) page,
/// or for any other link (web: Grm/Settings). The link is remembered per hotel.
class RequestSettingsScreen extends StatefulWidget {
  const RequestSettingsScreen({super.key});

  @override
  State<RequestSettingsScreen> createState() => _RequestSettingsScreenState();
}

class _RequestSettingsScreenState extends State<RequestSettingsScreen> {
  final LocationController _location = Get.put(LocationController());
  final DashboardController _dashboard = Get.isRegistered<DashboardController>()
      ? Get.find<DashboardController>()
      : Get.put(DashboardController());

  final TextEditingController _custom = TextEditingController();

  /// false = guest request page, true = custom link
  bool _customLink = false;

  /// Link the QR code shows now ('' = none generated)
  String _qrLink = '';

  late final Worker _hotelWorker;

  String get _hid => _location.selectedHotel.value?.hotelId ?? '';
  String get _ndid => _dashboard.user.value?.profile.ndid ?? '';

  String get _grmLink => _hid.isEmpty || _ndid.isEmpty
      ? ''
      : '${BaseUrl.grmSite}${FrontOfficeApiEndpoint.grmPage(_ndid, _hid)}';

  String get _nextLink => _customLink ? _custom.text.trim() : _grmLink;

  bool get _canGenerate {
    final link = _nextLink;
    if (link.isEmpty || link == _qrLink) return false;

    final uri = Uri.tryParse(link);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  @override
  void initState() {
    super.initState();
    _loadSaved();
    _hotelWorker = ever(_location.selectedHotel, (_) => _loadSaved());
  }

  @override
  void dispose() {
    _hotelWorker.dispose();
    _custom.dispose();
    super.dispose();
  }

  // ============================================================
  // SAVED LINK (per hotel, like the web's localStorage "qr:<hid>")
  // ============================================================

  String get _key => 'qr:$_hid';

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _qrLink = prefs.getString(_key) ?? '');
  }

  Future<void> _save(String link) async {
    final prefs = await SharedPreferences.getInstance();

    if (link.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, link);
    }

    if (mounted) setState(() => _qrLink = link);
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _qrLink));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Link copied')));
  }

  void _shareWhatsapp() {
    final message =
        'Raise a request during your stay using this link: $_qrLink';
    launchUrl(
      Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}'),
      mode: LaunchMode.externalApplication,
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = FoColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Request Settings')),
      body: SafeArea(
        child: Obx(() {
          // rebuild when the hotel / profile arrives
          _location.selectedHotel.value;
          _dashboard.user.value;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              FoSection(
                title: 'Link',
                children: [
                  Text(
                    'What should the QR code open?',
                    style: TextStyle(color: colors.subText, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Guest request page'),
                      ),
                      ButtonSegment(value: true, label: Text('Custom link')),
                    ],
                    selected: {_customLink},
                    onSelectionChanged: (value) =>
                        setState(() => _customLink = value.first),
                  ),
                  const SizedBox(height: 14),
                  if (!_customLink) ...[
                    Text(
                      'Guests use it to ask for items and services during their stay.',
                      style: TextStyle(color: colors.subText, fontSize: 12.5),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      _grmLink.isEmpty ? 'Loading...' : _grmLink,
                      style: TextStyle(color: colors.text, fontSize: 13),
                    ),
                  ] else
                    TextField(
                      controller: _custom,
                      keyboardType: TextInputType.url,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Link',
                        hintText: 'https://',
                        errorText:
                            _custom.text.trim().isNotEmpty &&
                                !_custom.text.trim().startsWith('http')
                            ? 'Enter a full link starting with https://'
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _canGenerate ? () => _save(_nextLink) : null,
                    icon: const Icon(Icons.qr_code_2_rounded),
                    label: Text(
                      _qrLink.isEmpty ? 'Generate QR code' : 'Update QR code',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FoBox(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'QR code',
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (_qrLink.isNotEmpty)
                          TextButton.icon(
                            onPressed: () => _save(''),
                            icon: const Icon(Icons.restart_alt, size: 18),
                            label: const Text('Reset'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_qrLink.isEmpty)
                      Container(
                        height: 220,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.qr_code_2_rounded,
                              size: 34,
                              color: colors.subText,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Generate the QR code to see it here.',
                              style: TextStyle(
                                color: colors.subText,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    else ...[
                      // always white, so the code stays scannable in dark mode
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: QrImageView(
                          data: _qrLink,
                          size: 220,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () => launchUrl(
                          Uri.parse(_qrLink),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: Text(
                          _qrLink,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.blue,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _copy,
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: const Text('Copy link'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _shareWhatsapp,
                            icon: const Icon(Icons.share_outlined, size: 18),
                            label: const Text('Share on WhatsApp'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
