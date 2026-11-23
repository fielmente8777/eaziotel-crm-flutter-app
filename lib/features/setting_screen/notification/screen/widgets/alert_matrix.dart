// ============================================================
// ALERT MATRIX  (web: Notification/components/AlertMatrix.jsx)
// Every lead source against every alert channel: on/off + who gets it.
// A table on wide screens; on phones each source lists its channels.
// ============================================================

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/notification_setting_controller.dart';
import '../../models/notification_settings.dart';
import 'notify_ui.dart';
import 'recipient_picker.dart';

/// One column of the matrix
class AlertColumn {
  const AlertColumn(this.channel, {this.disabled = false});

  final AlertChannel channel;
  final bool disabled;
}

class AlertMatrix extends StatelessWidget {
  const AlertMatrix({
    super.key,
    required this.controller,
    required this.columns,
  });

  final NotificationSettingController controller;
  final List<AlertColumn> columns;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 760;

        return Obx(() {
          final draft = controller.draft.value;
          if (draft == null) return const SizedBox.shrink();
          // team names come in later
          controller.dashboard.userNameResponse.value;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Container(
                  color: p.inner,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Expanded(flex: 10, child: _head('Lead source', p)),
                      for (final c in columns) ...[
                        const SizedBox(width: 14),
                        Expanded(
                          flex: 12,
                          child: Row(
                            children: [
                              _head(c.channel.label, p),
                              if (c.disabled) ...[
                                const SizedBox(width: 6),
                                const NotifyBadge('Off'),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              for (var i = 0; i < LeadSource.all.length; i++) ...[
                if (i > 0 || wide) Divider(height: 1, color: p.border),
                _SourceRow(
                  source: LeadSource.all[i],
                  alert: draft.source(LeadSource.all[i].key),
                  columns: columns,
                  controller: controller,
                  wide: wide,
                ),
              ],
            ],
          );
        });
      },
    );
  }

  Widget _head(String text, SettingPalette p) => Text(
    text.toUpperCase(),
    style: TextStyle(
      color: p.subText,
      fontSize: 10.5,
      fontWeight: FontWeight.w600,
      letterSpacing: .6,
    ),
  );
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.source,
    required this.alert,
    required this.columns,
    required this.controller,
    required this.wide,
  });

  final LeadSource source;
  final SourceAlert alert;
  final List<AlertColumn> columns;
  final NotificationSettingController controller;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    final title = Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: p.inner,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: p.border),
          ),
          child: Icon(source.icon, size: 17, color: p.subText),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                source.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                source.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.subText, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    );

    if (wide) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(flex: 10, child: title),
            for (final c in columns) ...[
              const SizedBox(width: 14),
              Expanded(flex: 12, child: _cell(context, c, showLabel: false)),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          for (final c in columns) ...[
            const SizedBox(height: 10),
            _cell(context, c, showLabel: true),
          ],
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, AlertColumn c, {required bool showLabel}) {
    final p = SettingPalette(context);
    final on = alert.isOn(c.channel);
    final chosen = alert.people(c.channel);
    final names = chosen.map((v) => controller.labelOf(v, c.channel)).toList();

    Future<void> pick() async {
      final result = await showRecipientPicker(
        context: context,
        title: '${source.label} · ${c.channel.label}',
        channel: c.channel,
        team: controller.recipients(c.channel),
        chosen: chosen,
      );
      if (result != null) {
        controller.setSourcePeople(source.key, c.channel, result);
      }
    }

    return Opacity(
      opacity: c.disabled ? .6 : 1,
      child: Row(
        children: [
          if (showLabel)
            SizedBox(
              width: 70,
              child: Text(
                c.channel.label,
                style: TextStyle(
                  color: p.subText,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          NotifySwitch(
            value: on,
            onChanged: c.disabled
                ? null
                : (v) => controller.setSourceOn(source.key, c.channel, v),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: NotifySelect(
              text: names.join(', '),
              placeholder: on ? 'Choose who gets it' : 'Off',
              onTap: c.disabled || !on ? null : pick,
            ),
          ),
        ],
      ),
    );
  }
}
