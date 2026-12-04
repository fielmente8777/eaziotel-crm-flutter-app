import 'package:eazotel/features/setting_screen/whatsapp/quick_replies/models/quick_reply_response.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/core/api/apiexception/api_exception.dart';
import 'package:eazotel/features/whatsapp/models/whatsapp_send_failure.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappMessageItem.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/conversation/whatsappUploadProgress.dart';
import 'package:eazotel/features/whatsapp/services/markConversationAsRead.dart';
import 'package:eazotel/features/whatsapp/services/whatsappMessegSand.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import 'package:eazotel/features/whatsapp/controller/whatsappController.dart';
import 'package:eazotel/features/whatsapp/controller/whatsapp_handling_controller.dart';
import 'package:eazotel/features/whatsapp/models/WhatsappSocketMessageModel.dart';
import 'package:image_picker/image_picker.dart';

class WhatsappConversationDetailController extends GetxController {
  final dynamic chat;

  final WhatsappController whatsappController;

  WhatsappConversationDetailController({
    required this.chat,
    required this.whatsappController,
  });

  // ============================================================
  // ATTACHMENT (GALLERY / IMAGE UPLOAD)
  // ============================================================

  final ImagePicker _picker = ImagePicker();
  final Rx<File?> pickedImage = Rx<File?>(null);
  final RxBool isUploading = false.obs;

  // ---- In-chat message search ----
  final RxBool isSearching = false.obs;
  final RxString searchQuery = ''.obs;

  void openSearch() => isSearching.value = true;

  void closeSearch() {
    isSearching.value = false;
    searchQuery.value = '';
  }

  // ============================================================
  // CONTROLLERS
  // ============================================================

  final ScrollController scrollController = ScrollController();

  final TextEditingController textController = TextEditingController();

  // ============================================================
  // UNREAD
  // ============================================================

  final RxInt initialUnreadCount = 0.obs;

  final RxBool isSending = false.obs;

  final RxInt newIncomingCount = 0.obs;

  final Set<String> _countedMessageIds = {};

  final Set<String> _knownSocketMessageIds = {};

  /// A new guest message arriving while the chat is open must be marked read
  /// again, so the guest's WhatsApp gets the blue "seen" ticks. Debounced so
  /// a burst of messages makes one call.
  Timer? _markReadDebounce;

  // ============================================================
  // MARK AS READ
  // ============================================================

  final Rxn<Map<String, dynamic>> markAsReadResponse =
      Rxn<Map<String, dynamic>>();

  final RxBool isMarkingAsRead = false.obs;

  // ============================================================
  // TEMPLATE SENDING
  // ============================================================

  final RxBool isTemplateSending = false.obs;

  final RxString selectedTemplateName = ''.obs;

  final RxString selectedTemplateLanguage = 'en_US'.obs;

  final RxList<String> selectedTemplateParams = <String>[].obs;

  final RxList<String> selectedTemplateParamsHeader = <String>[].obs;

  final RxString selectedTemplatePreview = ''.obs;

  // ============================================================
  // FLOW SENDING
  // ============================================================

  final RxBool isFlowSending = false.obs;

  // ============================================================
  // SOCKET WORKER
  // ============================================================

  late Worker _socketWorker;

  // ============================================================
  // GETTERS
  // ============================================================

  String get conversationId => chat.id ?? '';

  int get totalUnreadCount => initialUnreadCount.value + newIncomingCount.value;

  // ============================================================
  // SAFE MESSAGE (so the snackbar does not crash)
  // ============================================================

  void _showMessage(String title, String message) {
    try {
      if (Get.overlayContext != null) {
        Get.snackbar(title, message);
      } else {
        debugPrint('$title: $message');
      }
    } catch (e) {
      debugPrint('SNACKBAR ERROR: $e | $title: $message');
    }
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void onInit() {
    super.onInit();

    initialUnreadCount.value = chat.unreadCount ?? 0;

    whatsappController.setCurrentConversation(conversationId);

    _socketWorker = ever<List<WhatsappSocketMessageModel>>(
      whatsappController.socketMessages,
      (_) {
        _processSocketMessages();
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollToBottom(animated: false);
    });

    markConversationAsRead();
  }

  // ============================================================
  // SOCKET MESSAGE PROCESS
  // ============================================================

  void _processSocketMessages() {
    final messages = whatsappController.socketMessages;

    bool hasNewMessage = false;
    bool hasNewIncoming = false;

    for (final message in messages) {
      if (message.conversationId != conversationId) {
        continue;
      }

      final messageId = message.messageId ?? message.id;

      if (messageId == null || messageId.isEmpty) {
        continue;
      }

      if (_knownSocketMessageIds.contains(messageId)) {
        continue;
      }

      _knownSocketMessageIds.add(messageId);

      hasNewMessage = true;

      final isIncoming =
          message.direction == 'inbound' || message.sender == 'contact';

      if (isIncoming) {
        _countUnreadMessage(messageId);
        hasNewIncoming = true;
      }
    }

    if (hasNewMessage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (isClosed) return;

        scrollToBottom();
      });
    }

    // Chat is open and a new guest message came in -> send the read receipt
    // again so the guest sees the blue ticks (not only on first open).
    if (hasNewIncoming) {
      _markReadSoon();
    }
  }

  /// Debounced mark-as-read for messages that arrive while the chat is open.
  void _markReadSoon() {
    _markReadDebounce?.cancel();
    _markReadDebounce = Timer(const Duration(milliseconds: 700), () {
      if (isClosed) return;
      markConversationAsRead();
    });
  }

  // ============================================================
  // SELECT TEMPLATE
  // ============================================================

  void selectTemplate({
    required String templateName,
    required String templateLanguage,
    List<String> templateParams = const [],
    List<String> templateParamsHeader = const [],
    String preview = '',
  }) {
    selectedTemplateName.value = templateName;

    selectedTemplateLanguage.value = templateLanguage;

    selectedTemplateParams.assignAll(templateParams);

    selectedTemplateParamsHeader.assignAll(templateParamsHeader);

    selectedTemplatePreview.value = preview;

    debugPrint('==================================================');
    debugPrint('TEMPLATE SELECTED');
    debugPrint('NAME: $templateName');
    debugPrint('LANGUAGE: $templateLanguage');
    debugPrint('BODY PARAMS: $templateParams');
    debugPrint('HEADER PARAMS: $templateParamsHeader');
    debugPrint('PREVIEW: $preview');
    debugPrint('==================================================');
  }

  // ============================================================
  // CLEAR SELECTED TEMPLATE
  // ============================================================

  void clearSelectedTemplate() {
    selectedTemplateName.value = '';

    selectedTemplateLanguage.value = 'en_US';

    selectedTemplateParams.clear();

    selectedTemplateParamsHeader.clear();

    selectedTemplatePreview.value = '';
  }

  // ============================================================
  // SEND TEMPLATE MESSAGE
  // ============================================================

  Future<bool> sendTemplateMessage({
    String? templateName,
    String? templateLanguage,
    List<String>? templateParams,
    List<String>? templateParamsHeader,
    String? preview,
  }) async {
    final phone = chat.phone?.toString().trim() ?? '';

    if (phone.isEmpty) {
      debugPrint('TEMPLATE SEND: PHONE EMPTY');

      _showMessage('Error', 'Customer phone number not found');

      return false;
    }

    final finalTemplateName = templateName?.trim().isNotEmpty == true
        ? templateName!.trim()
        : selectedTemplateName.value.trim();

    if (finalTemplateName.isEmpty) {
      debugPrint('TEMPLATE SEND: TEMPLATE NAME EMPTY');

      _showMessage('Error', 'Please select a WhatsApp template');

      return false;
    }

    final finalLanguage = templateLanguage?.trim().isNotEmpty == true
        ? templateLanguage!.trim()
        : selectedTemplateLanguage.value.trim();

    final finalParams = templateParams ?? selectedTemplateParams.toList();

    final finalHeaderParams =
        templateParamsHeader ?? selectedTemplateParamsHeader.toList();

    final finalPreview = preview ?? selectedTemplatePreview.value;

    isTemplateSending.value = true;

    final tempMessageId =
        'temp_template_${DateTime.now().microsecondsSinceEpoch}';

    // LOCAL UI FIRST
    final localText = finalPreview.trim().isNotEmpty
        ? finalPreview.trim()
        : 'Template: $finalTemplateName';

    whatsappController.addSentMessageToCurrentConversation(
      phone: phone,
      text: localText,
      messageId: tempMessageId,
      messageType: 'template',
      caption: localText,
      raw: whatsappTemplateRaw(
        name: finalTemplateName,
        language: finalLanguage,
        params: finalParams,
        headerParams: finalHeaderParams,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isClosed) {
        scrollToBottom();
      }
    });

    // API CALL
    try {
      final response = await WhatsappMessageSand.sendWhatsappTemplate(
        hid: whatsappController.hid,
        phone: phone,
        templateName: finalTemplateName,
        templateLanguage: finalLanguage,
        templateParams: finalParams,
        templateParamsHeader: finalHeaderParams,
      );

      debugPrint('TEMPLATE SEND SUCCESS: ${response.body}');

      try {
        final decoded = jsonDecode(response.body);

        final realMessageId = decoded['result']?['docs']?['messageId']
            ?.toString();

        debugPrint('TEMPLATE REAL MESSAGE ID: $realMessageId');

        // TEMP ID -> REAL ID
        if (realMessageId != null && realMessageId.isNotEmpty) {
          whatsappController.updateMessageId(
            tempId: tempMessageId,
            realId: realMessageId,
          );
        }
      } catch (e) {
        debugPrint('TEMPLATE RESPONSE PARSE ERROR: $e');
      }

      clearSelectedTemplate();

      return true;
    } catch (e, stackTrace) {
      debugPrint('TEMPLATE SEND ERROR: $e');

      debugPrintStack(stackTrace: stackTrace);

      _markSendFailed(tempMessageId, e);

      return false;
    } finally {
      isTemplateSending.value = false;
    }
  }

  // ============================================================
  // SEND FLOW MESSAGE
  // (local list update + API + temp id -> real id
  //  happens in WhatsappController.sendFlowMessage)
  // ============================================================

  Future<bool> sendFlowMessage({
    required String flowId,
    required String body,
    String header = '',
    String footer = '',
    String ctaText = 'Fill Details',
  }) async {
    if (isFlowSending.value) return false;

    final phone = chat.phone?.toString().trim() ?? '';

    if (phone.isEmpty) {
      _showMessage('Error', 'Customer phone number not found');
      return false;
    }

    if (flowId.trim().isEmpty) {
      _showMessage('Error', 'Please select a flow');
      return false;
    }

    if (body.trim().isEmpty) {
      _showMessage('Error', 'Flow message body is required');
      return false;
    }

    isFlowSending.value = true;

    try {
      final ok = await whatsappController.sendFlowMessage(
        conversationId: conversationId,
        phone: phone,
        flowId: flowId,
        body: body,
        header: header,
        footer: footer,
        ctaText: ctaText,
      );

      if (ok) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!isClosed) scrollToBottom();
        });
      } else {
        _showMessage('Error', 'Flow send nahi hua, dobara try karein');
      }

      return ok;
    } finally {
      isFlowSending.value = false;
    }
  }

  // ============================================================
  // MARK AS READ
  // ============================================================

  Future<void> markConversationAsRead() async {
    try {
      final id = chat.id?.toString() ?? '';

      if (id.isEmpty) {
        debugPrint('❌ Conversation ID is empty');
        return;
      }

      isMarkingAsRead.value = true;

      final response = await MarkConversationAsRead.markConversationAsRead(
        conversationId: id,
      );

      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        markAsReadResponse.value = decoded;

        if (decoded['success'] == true) {
          clearUnread();
          whatsappController.markReadInList(id);

          // The answer has the conversation with its fresh handling (AI /
          // who replies): the message box follows it
          final result = decoded['result'];
          final docs = result is Map ? result['docs'] : null;
          final tag = 'whatsapp_chat_$id';
          if (docs is Map &&
              Get.isRegistered<WhatsappHandlingController>(tag: tag)) {
            Get.find<WhatsappHandlingController>(
              tag: tag,
            ).applyFresh(Map<String, dynamic>.from(docs));
          }
        }
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Mark conversation as read failed: $e');

      debugPrintStack(stackTrace: stackTrace);
    } finally {
      isMarkingAsRead.value = false;
    }
  }

  // ============================================================
  // GALLERY / CAMERA PICK
  // (The Android Photo Picker and the system camera app are used, so
  //  no storage / camera permission is needed in the manifest)
  // ============================================================

  // WhatsApp video limit
  static const int _maxVideoBytes = 16 * 1024 * 1024;

  bool _isVideoPath(String path) {
    final lower = path.toLowerCase();

    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.3gp') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.webm') ||
        lower.endsWith('.avi');
  }

  /// Whether the file in the preview is a video or an image
  bool get pickedIsVideo {
    final file = pickedImage.value;

    return file != null && _isVideoPath(file.path);
  }

  /// Pick an image or video from the gallery
  Future<void> pickImageFromGallery() async {
    try {
      final XFile? x = await _picker.pickMedia(
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (x == null) return;

      if (_isVideoPath(x.path)) {
        // WhatsApp accepts only MP4 videos, up to 16 MB
        if (!x.path.toLowerCase().endsWith('.mp4')) {
          _showMessage('Video', 'Sirf MP4 video bheji ja sakti hai');

          return;
        }

        if (await File(x.path).length() > _maxVideoBytes) {
          _showMessage('Video', 'Video 16 MB se chhoti honi chahiye');

          return;
        }
      }

      pickedImage.value = File(x.path);
    } catch (e, st) {
      debugPrint('PICK MEDIA ERROR: $e');
      debugPrintStack(stackTrace: st);

      _showMessage('Error', 'File select nahi ho payi');
    }
  }

  /// Take a photo with the camera — it shows in the preview like a gallery image
  Future<void> pickImageFromCamera() => _pickImage(ImageSource.camera);

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? x = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (x == null) return;

      pickedImage.value = File(x.path);
    } catch (e, st) {
      debugPrint('PICK IMAGE ERROR: $e');
      debugPrintStack(stackTrace: st);

      _showMessage(
        'Error',
        source == ImageSource.camera
            ? 'Camera se photo nahi li ja saki'
            : 'Image select nahi ho payi',
      );
    }
  }

  // ============================================================
  // LOCATION (send as Google Maps link)
  // ============================================================

  /// Sends the place picked in the location picker.
  /// In the chat this link message shows as a map card.
  Future<void> sendLocation({
    required double latitude,
    required double longitude,
    String name = '',
  }) async {
    final link =
        'https://maps.google.com/?q=${latitude.toStringAsFixed(6)},'
        '${longitude.toStringAsFixed(6)}';

    final label = name.trim().isEmpty ? 'Location' : name.trim();

    await _sendText('📍 $label\n$link');
  }
  // ============================================================
  // IMAGE CACHE HELPERS
  // WhatsappMediaController expects this file name:
  //   <documents>/whatsapp_image_<safeMessageId>.<ext>
  // ============================================================

  Future<File> _cachedImageFile(
    String messageId,
    String extension, {
    bool isVideo = false,
  }) async {
    final dir = await getApplicationDocumentsDirectory();

    final safeId = (messageId.isEmpty ? 'unknown' : messageId).replaceAll(
      RegExp(r'[^a-zA-Z0-9_-]'),
      '_',
    );

    // For videos WhatsappMediaController looks for "whatsapp_video_"
    final prefix = isVideo ? 'whatsapp_video' : 'whatsapp_image';

    return File('${dir.path}/${prefix}_$safeId.$extension');
  }

  String _imageExtension(String path) {
    final lower = path.toLowerCase();

    if (lower.endsWith('.mp4')) return 'mp4';
    if (lower.endsWith('.png')) return 'png';
    if (lower.endsWith('.webp')) return 'webp';

    return 'jpg';
  }

  String _mimeFromExtension(String extension) {
    switch (extension) {
      case 'mp4':
        return 'video/mp4';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  // ============================================================
  // SEND PICKED IMAGE
  // ============================================================

  Future<void> _sendPickedImage() async {
    final file = pickedImage.value;

    if (file == null) return;

    final phone = chat.phone?.toString().trim() ?? '';

    if (phone.isEmpty) {
      _showMessage('Error', 'Customer phone number not found');

      return;
    }

    final caption = textController.text.trim();

    final extension = _imageExtension(file.path);

    final mimeType = _mimeFromExtension(extension);

    final isVideo = extension == 'mp4';

    final tempMessageId = 'temp_img_${DateTime.now().microsecondsSinceEpoch}';

    isUploading.value = true;

    File? cachedFile;

    try {
      // 1) Copy the image to app storage (named with the temp id)
      final target = await _cachedImageFile(
        tempMessageId,
        extension,
        isVideo: isVideo,
      );

      cachedFile = await file.copy(target.path);

      // 2) Show it in the chat right away (like WhatsApp)
      whatsappController.addSentMessageToCurrentConversation(
        phone: phone,
        text: caption.isNotEmpty
            ? caption
            : (isVideo ? '🎥 Video' : '📷 Photo'),
        messageId: tempMessageId,
        messageType: isVideo ? 'video' : 'image',
        caption: caption,
        media: {'id': tempMessageId, 'mimeType': mimeType},
      );

      pickedImage.value = null;

      textController.clear();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!isClosed) {
          scrollToBottom();
        }
      });

      // 3) Upload to the server (progress shows over the image / video)
      WhatsappUploadProgress.update(tempMessageId, 0);

      final response = await WhatsappMessageSand.sendWhatsappImage(
        hid: whatsappController.hid,
        phone: phone,
        file: file,
        caption: caption,
        // 100% only when the server answers; stay at 99% until then
        onProgress: (value) => WhatsappUploadProgress.update(
          tempMessageId,
          value > 0.99 ? 0.99 : value,
        ),
      );

      debugPrint('IMAGE SEND SUCCESS: ${response.body}');

      // 4) Got the real message id -> rename the file, then replace the id
      String? realMessageId;

      try {
        final decoded = jsonDecode(response.body);

        realMessageId = decoded['result']?['docs']?['messageId']?.toString();
      } catch (e) {
        debugPrint('IMAGE RESPONSE PARSE ERROR: $e');
      }

      if (realMessageId != null && realMessageId.isNotEmpty) {
        try {
          final realFile = await _cachedImageFile(
            realMessageId,
            extension,
            isVideo: isVideo,
          );

          if (await realFile.exists()) {
            await realFile.delete();
          }

          await cachedFile.rename(realFile.path);
        } catch (e) {
          debugPrint('IMAGE CACHE RENAME ERROR: $e');
        }

        whatsappController.updateMessageId(
          tempId: tempMessageId,
          realId: realMessageId,
        );
      }
    } catch (e, st) {
      debugPrint('IMAGE SEND ERROR: $e');
      debugPrintStack(stackTrace: st);

      // Failed -> remove the message from the chat, put the image back in the preview
      try {
        await whatsappController.deleteMessages([tempMessageId]);
      } catch (_) {}

      try {
        if (cachedFile != null && await cachedFile.exists()) {
          await cachedFile.delete();
        }
      } catch (_) {}

      pickedImage.value = file;

      if (caption.isNotEmpty) {
        textController.text = caption;
      }

      final message = e is ApiException
          ? e.message
          : (isVideo
                ? 'Video send nahi hui, dobara try karein'
                : 'Image send nahi hui, dobara try karein');

      _showMessage('Error', message);
    } finally {
      WhatsappUploadProgress.clear(tempMessageId);

      isUploading.value = false;
    }
  }

  // ============================================================
  // SEND BUTTON HANDLER (image if there is one, otherwise text)
  // ============================================================

  Future<void> sendMessage() async {
    if (pickedImage.value != null) {
      // Only one file uploads at a time (text can still be sent meanwhile)
      if (isUploading.value) {
        _showMessage('Please wait', 'Pehli file abhi upload ho rahi hai');

        return;
      }

      await _sendPickedImage();

      return;
    }

    final text = textController.text.trim();

    if (text.isEmpty) {
      return;
    }

    textController.clear();

    await _sendText(text);
  }

  // ============================================================
  // SEND NORMAL TEXT MESSAGE
  // ============================================================

  /// true = the server took it
  Future<bool> _sendText(String text) async {
    final phone = chat.phone?.toString() ?? '';

    if (phone.isEmpty) {
      return false;
    }

    final tempMessageId = 'temp_${DateTime.now().microsecondsSinceEpoch}';

    // UI FIRST
    whatsappController.addSentMessageToCurrentConversation(
      phone: phone,
      text: text,
      messageId: tempMessageId,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isClosed) {
        scrollToBottom();
      }
    });

    // API
    try {
      final response = await WhatsappMessageSand.sendWhatsappMessage(
        hid: whatsappController.hid,
        phone: phone,
        text: text,
      );

      debugPrint('WHATSAPP SEND SUCCESS: ${response.body}');

      try {
        final decoded = jsonDecode(response.body);

        final realMessageId = decoded['result']?['docs']?['messageId']
            ?.toString();

        debugPrint('REAL MESSAGE ID: $realMessageId');

        if (realMessageId != null && realMessageId.isNotEmpty) {
          whatsappController.updateMessageId(
            tempId: tempMessageId,
            realId: realMessageId,
          );
        }
      } catch (e) {
        debugPrint('MESSAGE ID PARSE ERROR: $e');
      }
      return true;
    } catch (e) {
      debugPrint('SEND MESSAGE ERROR: $e');

      _markSendFailed(tempMessageId, e);
      return false;
    }
  }

  // ============================================================
  // QUICK REPLY (web useSendMessage.sendQuickReply)
  // A saved reply: its texts and files, one message each, in order. Stops
  // at the first failure (the rest would arrive out of context).
  // ============================================================

  final isQuickReplySending = false.obs;

  Future<void> sendQuickReply(QuickReply reply) async {
    if (isQuickReplySending.value) return;
    final phone = chat.phone?.toString().trim() ?? '';
    if (phone.isEmpty) {
      _showMessage('Error', 'Customer phone number not found');
      return;
    }

    isQuickReplySending.value = true;
    try {
      for (final item in reply.sortedItems) {
        if (item.type == 'text') {
          if (item.text.trim().isEmpty) continue;
          if (!await _sendText(item.text)) return;
          continue;
        }
        for (final media in item.media) {
          if (!await _sendMediaUrl(phone, item.type, media)) return;
        }
      }
    } finally {
      isQuickReplySending.value = false;
    }
  }

  Future<bool> _sendMediaUrl(
    String phone,
    String type,
    QuickReplyMedia media,
  ) async {
    final tempMessageId = 'temp_qr_${DateTime.now().microsecondsSinceEpoch}';
    final label = switch (type) {
      'image' => '📷 Photo',
      'video' => '🎥 Video',
      _ => media.fileName.isNotEmpty ? '📄 ${media.fileName}' : '📄 File',
    };
    final mediaMap = {
      'url': media.url,
      'mimeType': media.mimeType,
      'filename': media.fileName,
    };

    whatsappController.addSentMessageToCurrentConversation(
      phone: phone,
      text: label,
      messageId: tempMessageId,
      messageType: type,
      media: mediaMap,
      raw: {'media': mediaMap},
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isClosed) scrollToBottom();
    });

    try {
      final response = await WhatsappMessageSand.sendWhatsappMediaUrl(
        hid: whatsappController.hid,
        phone: phone,
        url: media.url,
        mimeType: media.mimeType,
        filename: media.fileName,
      );
      try {
        final realMessageId = jsonDecode(
          response.body,
        )['result']?['docs']?['messageId']?.toString();
        if (realMessageId != null && realMessageId.isNotEmpty) {
          whatsappController.updateMessageId(
            tempId: tempMessageId,
            realId: realMessageId,
          );
        }
      } catch (e) {
        debugPrint('QUICK REPLY MEDIA ID PARSE ERROR: $e');
      }
      return true;
    } catch (e) {
      debugPrint('QUICK REPLY MEDIA SEND ERROR: $e');
      _markSendFailed(tempMessageId, e);
      return false;
    }
  }

  // ============================================================
  // FAILED MESSAGE: TRY AGAIN (web useSendMessage resend)
  // ============================================================

  void _markSendFailed(String id, Object error) {
    whatsappController.setMessageSendState(id, 'failed');

    AppSnackbar.error(
      'Could not send the message',
      message: error is ApiException ? error.message : null,
    );
  }

  final Set<String> _resending = {};

  Future<void> resend(WhatsappMessageItem message) async {
    final id = message.messageId ?? message.id ?? '';
    final payload = message.resendPayload(chat.phone?.toString() ?? '');

    if (payload == null || id.isEmpty) {
      AppSnackbar.error(
        'This message cannot be sent again',
        message: 'Please send a new one.',
      );
      return;
    }

    if (!_resending.add(id)) return;

    whatsappController.setMessageSendState(id, 'sending');

    try {
      final response = await WhatsappMessageSand.resendMessage(
        hid: whatsappController.hid,
        payload: {
          ...payload,
          // a local message never reached the server: nothing to reuse
          if (!id.startsWith('temp')) 'retryOf': id,
        },
      );

      String? newId;
      try {
        newId = jsonDecode(
          response.body,
        )['result']?['docs']?['messageId']?.toString();
      } catch (e) {
        debugPrint('RESEND RESPONSE PARSE ERROR: $e');
      }

      whatsappController.finishResend(oldId: id, newId: newId);

      // WhatsApp has only accepted it: delivery can still fail after this
      AppSnackbar.success('Sent to WhatsApp', message: 'Waiting for delivery');
    } catch (e) {
      debugPrint('RESEND ERROR: $e');
      _markSendFailed(id, e);
    } finally {
      _resending.remove(id);
    }
  }

  // ============================================================
  // UNREAD
  // ============================================================

  void _countUnreadMessage(String messageId) {
    if (_countedMessageIds.contains(messageId)) {
      return;
    }

    _countedMessageIds.add(messageId);

    newIncomingCount.value++;
  }

  void clearUnread() {
    initialUnreadCount.value = 0;

    newIncomingCount.value = 0;
  }

  // ============================================================
  // SCROLL
  // ============================================================

  void scrollToBottom({bool animated = true}) {
    if (!scrollController.hasClients) {
      return;
    }

    if (animated) {
      scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      scrollController.jumpTo(0);
    }
  }

  // ============================================================
  // CLOSE
  // ============================================================

  @override
  void onClose() {
    _socketWorker.dispose();
    _markReadDebounce?.cancel();

    if (whatsappController.currentConversationId.value == conversationId) {
      whatsappController.setCurrentConversation('');
    }

    scrollController.dispose();

    textController.dispose();

    super.onClose();
  }
}
