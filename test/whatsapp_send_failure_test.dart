import 'package:eazotel/features/whatsapp/models/whatsapp_send_failure.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageBubble.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageItem.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsapp_extra_messages.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsapp_send_failure_note.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  _bubbleTests();

  group('reason', () {
    test('known code: own words, retry only when it can help', () {
      final billing = WhatsappSendFailure.fromJson({'code': 131042});
      expect(billing.text, contains('billing'));
      expect(billing.canRetry, isTrue);
      expect(WhatsappSendFailure.fromJson({'code': 131031}).canRetry, isFalse);
      expect(WhatsappSendFailure.fromJson({'code': '131026'}).canRetry, isTrue);
    });

    test('unknown code: Meta title, else message', () {
      expect(
        WhatsappSendFailure.fromJson({
          'code': 1,
          'title': 'T',
          'message': 'M',
        }).text,
        'T',
      );
      expect(WhatsappSendFailure.fromJson({'message': 'M'}).text, 'M');
    });

    test('old failed message has no reason, retry stays', () {
      final none = WhatsappSendFailure.fromJson(null);
      expect(none.text, '');
      expect(none.canRetry, isTrue);
    });
  });

  group('resend payload', () {
    test('real saved template (4 Nov failed message)', () {
      const item = WhatsappMessageItem(
        messageType: 'template',
        raw: {
          'template': {
            'template': {
              'language': {'code': 'en_US'},
              'name': 'lead_notification',
              'components': [
                {
                  'type': 'body',
                  'parameters': [
                    {'type': 'text', 'text': 'Eazbot'},
                    {'type': 'text', 'text': 'John'},
                  ],
                },
              ],
            },
            'type': 'template',
          },
        },
      );
      expect(item.resendPayload('91'), {
        'phone': '91',
        'templateName': 'lead_notification',
        'templateLanguage': 'en_US',
        'templateParams': ['Eazbot', 'John'],
        'templateParamsHeader': null,
      });
    });

    test('template sent from this phone resends as a template', () {
      final item = WhatsappMessageItem(
        messageType: 'template',
        body: 'Preview text',
        raw: whatsappTemplateRaw(
          name: 'offer',
          language: 'en',
          params: const ['A'],
          headerParams: const ['H'],
        ),
      );
      final payload = item.resendPayload('91')!;
      expect(payload['templateName'], 'offer');
      expect(payload['templateParams'], ['A']);
      expect(payload['templateParamsHeader'], {'type': 'text', 'text': 'H'});
      expect(payload.containsKey('text'), isFalse);
    });

    test('text, media, and what cannot be resent', () {
      const text = WhatsappMessageItem(messageType: 'text', body: 'hi');
      expect(text.resendPayload('91'), {'phone': '91', 'text': 'hi'});

      const image = WhatsappMessageItem(
        messageType: 'image',
        media: {'id': '77', 'mimeType': 'image/jpeg'},
      );
      expect(image.resendPayload('91')?['file'], {
        'mediaId': '77',
        'mimetype': 'image/jpeg',
      });

      const local = WhatsappMessageItem(
        messageType: 'image',
        media: {'id': 'temp_img_1'},
      );
      expect(local.resendPayload('91'), isNull);

      const flow = WhatsappMessageItem(messageType: 'interactive');
      expect(flow.resendPayload('91'), isNull);

      const reaction = WhatsappMessageItem(messageType: 'reaction');
      expect(reaction.resendPayload('91'), isNull);
    });
  });

  test('only outgoing messages count as failed', () {
    const out = WhatsappMessageItem(direction: 'outbound', status: 'failed');
    const incoming = WhatsappMessageItem(
      direction: 'inbound',
      status: 'failed',
    );
    expect(out.isFailed, isTrue);
    expect(incoming.isFailed, isFalse);
  });
}

void _bubbleTests() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('failed template: reason inside the bubble, retry on billing', (
    tester,
  ) async {
    await pump(
      tester,
      WhatsappMessageBubble(
        ndid: 'n',
        onResend: (_) {},
        message: const WhatsappMessageItem(
          direction: 'outbound',
          status: 'failed',
          messageType: 'template',
          body: 'You have received a new lead',
          raw: {
            'failure': {'code': 131042},
          },
        ),
      ),
    );
    expect(
      find.text(
        'Not sent: WhatsApp billing issue on this account. Contact your admin.',
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(WaBubbleShell),
        matching: find.byType(WhatsappSendFailureNote),
      ),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed text: Try again calls resend with that message', (
    tester,
  ) async {
    WhatsappMessageItem? sent;
    const message = WhatsappMessageItem(
      direction: 'outbound',
      status: 'failed',
      messageType: 'text',
      body: 'Hello',
    );
    await pump(
      tester,
      WhatsappMessageBubble(
        ndid: 'n',
        onResend: (m) => sent = m,
        message: message,
      ),
    );
    expect(find.text('Not sent.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(sent, same(message));
    expect(tester.takeException(), isNull);
  });

  testWidgets('sent message shows no note', (tester) async {
    await pump(
      tester,
      const WhatsappMessageBubble(
        ndid: 'n',
        message: WhatsappMessageItem(
          direction: 'outbound',
          status: 'sent',
          messageType: 'text',
          body: 'Hello',
        ),
      ),
    );
    expect(find.byType(WhatsappSendFailureNote), findsNothing);
  });
}
