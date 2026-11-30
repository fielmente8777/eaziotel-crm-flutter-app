// ============================================================
// RECIPIENT PICKER  (web: SelectMenu multiple)
// Bottom sheet: tick the team members who get this alert.
// People chosen before who are no longer on the team stay in the list.
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../models/notification_recipient.dart';
import '../../models/notification_settings.dart';

/// Returns the new list, or null when closed without Done
Future<List<String>?> showRecipientPicker({
  required BuildContext context,
  required String title,
  required AlertChannel channel,
  required List<NotificationRecipient> team,
  required List<String> chosen,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _RecipientSheet(
      title: title,
      channel: channel,
      team: team,
      chosen: chosen,
    ),
  );
}

class _Option {
  const _Option(this.value, this.name, this.detail);

  final String value;
  final String name;
  final String detail;
}

class _RecipientSheet extends StatefulWidget {
  const _RecipientSheet({
    required this.title,
    required this.channel,
    required this.team,
    required this.chosen,
  });

  final String title;
  final AlertChannel channel;
  final List<NotificationRecipient> team;
  final List<String> chosen;

  @override
  State<_RecipientSheet> createState() => _RecipientSheetState();
}

class _RecipientSheetState extends State<_RecipientSheet> {
  late final List<_Option> _options;
  late final Set<String> _picked;

  bool get _isPhone => widget.channel == AlertChannel.phone;

  @override
  void initState() {
    super.initState();
    _picked = {};
    _options = [];

    for (final member in widget.team) {
      final value = _isPhone ? member.phone : member.email;
      // the saved value can be written differently (+91 ...): keep that one
      final saved = widget.chosen.firstWhere(
        (c) => _isPhone ? member.hasPhone(c) : member.hasEmail(c),
        orElse: () => '',
      );
      final key = saved.isEmpty ? value : saved;
      if (_options.any((o) => o.value == key)) continue;
      _options.add(_Option(key, member.name, value));
      if (saved.isNotEmpty) _picked.add(key);
    }
    for (final value in widget.chosen) {
      if (_options.any((o) => o.value == value)) continue;
      _options.add(_Option(value, value, 'Not on the team any more'));
      _picked.add(value);
    }
  }

  void _toggle(String value) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_picked.remove(value)) _picked.add(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .8,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          widget.title,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${_picked.length} selected',
                          style: TextStyle(color: p.subText, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.close_rounded,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            if (_options.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _isPhone
                      ? 'No team member has a phone number yet. Add one under '
                            'Settings → Team.'
                      : 'No team member has an email address yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.subText, fontSize: 13),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: _options.length,
                  itemBuilder: (_, i) {
                    final o = _options[i];
                    return CheckboxListTile(
                      value: _picked.contains(o.value),
                      onChanged: (_) => _toggle(o.value),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        o.name,
                        style: TextStyle(color: p.text, fontSize: 14),
                      ),
                      subtitle: o.detail == o.name
                          ? null
                          : Text(
                              o.detail,
                              style: TextStyle(color: p.subText, fontSize: 12),
                            ),
                    );
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: AppButton(
                label: 'Done',
                expand: true,
                onPressed: () => Navigator.pop(context, [
                  for (final o in _options)
                    if (_picked.contains(o.value)) o.value,
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
