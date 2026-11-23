// ============================================================
// TEMPLATE META  (web: notificationUtils.js templateMeta)
// What the backend needs to send a template after a call.
// ============================================================

import 'package:eazotel/features/whatsapp/models/whatsappTemaplateModle.dart';
import 'package:get/get.dart';

Map<String, dynamic> templateMetaOf(WhatsappTemplate template) {
  TemplateComponent? part(String type) => template.components?.firstWhereOrNull(
    (c) => c.type?.toUpperCase() == type,
  );

  final header = part('HEADER');
  final body = part('BODY');

  return {
    'name': template.name,
    'language': template.language,
    'bodyText': body?.text ?? '',
    'variables': body?.example?.bodyText?.firstOrNull ?? <String>[],
    'headerVariables': header?.example?.headerText ?? <String>[],
    'headerType': header?.format,
    'buttons': [
      for (final b in part('BUTTONS')?.buttons ?? <TemplateButton>[])
        {
          'type': b.type,
          'text': b.text,
          if (b.url != null) 'url': b.url,
          if (b.example != null) 'example': b.example,
        },
    ],
  };
}
