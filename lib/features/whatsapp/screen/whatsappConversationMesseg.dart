import 'package:eazotel/features/whatsapp/controller/WhatsappConversationMesseg.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappController.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappTemplateController.dart';
import 'package:eazotel/features/whatsapp/controller/whatsapp_handling_controller.dart';
import 'package:eazotel/features/whatsapp/models/whatsappMessegesLeads.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsappHeadeerWidget/whatsappConversationHeader.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsappbotumwidget/whatsappMessageInput.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsappbotumwidget/whatsapp_handling_footer.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageList.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WhatsappConversationMesseg extends StatefulWidget {
  final WhatsappConversationModel chat;
  final Whatsapptemplatecontroller whatsapptemplate;
  const WhatsappConversationMesseg({
    super.key,
    required this.chat,
    required this.whatsapptemplate,
  });

  @override
  State<WhatsappConversationMesseg> createState() =>
      _WhatsappConversationMessegState();
}

class _WhatsappConversationMessegState
    extends State<WhatsappConversationMesseg> {
  late final WhatsappController whatsappController;
  late final WhatsappConversationDetailController controller;
  late final WhatsappHandlingController handling;

  WhatsappConversationModel get chat => widget.chat;

  String get tag => 'whatsapp_chat_${chat.id}';

  // Controllers made once when the chat opens and deleted when it closes
  // (before: made again on every rebuild, e.g. keyboard, and never deleted,
  // so every chat ever opened kept listening to the socket)
  @override
  void initState() {
    super.initState();
    whatsappController = Get.find<WhatsappController>();
    _drop();
    controller = Get.put(
      WhatsappConversationDetailController(
        chat: chat,
        whatsappController: whatsappController,
      ),
      tag: tag,
    );
    // Kaun reply karega (AI / team / flow) -> Take over
    handling = Get.put(WhatsappHandlingController(chat: chat), tag: tag);
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  void _drop() {
    if (Get.isRegistered<WhatsappConversationDetailController>(tag: tag)) {
      Get.delete<WhatsappConversationDetailController>(tag: tag, force: true);
    }
    if (Get.isRegistered<WhatsappHandlingController>(tag: tag)) {
      Get.delete<WhatsappHandlingController>(tag: tag, force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    // When the chat closes, clear the "open chat", otherwise this chat's new messages
    // so neither unread grows nor a notification comes
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop &&
            whatsappController.currentConversationId.value == chat.id) {
          whatsappController.clearCurrentConversation();
        }
      },
      child: Scaffold(
        // Chat background like WhatsApp (light: beige, dark: deep)
        backgroundColor: WaPalette(context).wallpaper,
        appBar: WhatsappConversationHeader(
          chat: chat,
          whatsappController: whatsappController,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: WhatsappMessageList(
                  chatdetail: chat,
                  controller: controller,
                ),
              ),
              // FloatingActionButton(
              //   onPressed: () {
              //     debugPrint(lastmesttime);
              //     // debugPrint(whatsappTemplateResponse2.toString());
              //   },

              //   child: const Icon(Icons.add),
              // ),
              // When AI / a teammate / a flow is replying, a "Take over" bar instead of
              // the message box (same as the web dashboard)
              WhatsappHandlingFooter(
                controller: handling,
                input: WhatsappMessageInput(
                  controller: controller,
                  chatdetail: chat,
                  whatsappController: whatsappController,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
