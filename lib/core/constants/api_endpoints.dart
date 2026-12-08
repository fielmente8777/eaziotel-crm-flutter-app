class AuthApiEndpoint {
  AuthApiEndpoint._();

  static const String login = '/eazotel/ceateuser';

  static const String changePassword = '/eazotel/edit/password';

  static const String signup = '/eazotel/createwebsite';

  static const String sendOtp = '/auth/send-otp';

  static const String verifyOtp = '/auth/verify-otp';

  static const String resendOtp = '/auth/resend-otp';

  /// POST { email } -> 6-digit code by email (BaseUrl.production2, no login)
  static const String forgotPassword = '/api/v1/auth/forgot-password';

  /// POST { email, otp, password } (BaseUrl.production2, no login)
  static const String resetPassword = '/api/v1/auth/reset-password';

  static const String getUserProfile = '/eazotel/getuser';

  static const String UserProfile = '/user';

  // Details of the logged-in user (User.emailId) — with Bearer token
  static const String userDetails = '/user/user-details';

  /// Owner: all client accounts (data[])
  static const String allClients = '/admin/get-all-clients';

  /// Owner: go into a client account. POST { Email } -> { Status, Token }
  static const String switchAccount = '/admin/switch-account';

  static const String updateProfile = '/auth/profile';

  /// Hotel location (gian). POST = new, PUT/DELETE = /<hotelId>
  /// Answer: result.hotels = { hotelId: { local, city, ... } } (the full new list)
  static const String profileHotels = '/api/v1/profile/hotels';

  static String profileHotel(String hotelId) =>
      '/api/v1/profile/hotels/${Uri.encodeComponent(hotelId)}';

  /// PUT {marketingEmail} (gian) -> result {marketingEmail}
  static const String marketingEmail = '/api/v1/profile/marketing-email';

  static const String deleteAccount = '/auth/delete-account';

  static const String refreshToken = '/auth/refresh-token';
}

// ============================================================
// DASHBOARD
// ============================================================

class DashboardApiEndpoint {
  DashboardApiEndpoint._();

  static const String analytics = '/api/v1/analytics/';
}

// ============================================================
// LEADS
// ============================================================

class LeadsApiEndpoint {
  LeadsApiEndpoint._();

  static const String getLeads = '/api/v1/leads/get';

  /// POST (production) - one lead by hand (web AddLeadDialog)
  static const String addLead = '/eazotel/addcontacts';

  /// POST ?hid= (production2) - body is a JSON list of leads from a CSV
  static const String importLeads = '/api/v1/leads/import';

  /// POST ?hid= / POST {ndid, otp} (production2) - code that guards the export
  static const String sendExportOtp = '/api/v1/otp/send-otp';
  static const String verifyExportOtp = '/api/v1/otp/verify-otp';

  static String updateLead(String id) {
    return '/leads/$id';
  }

  /// POST (production2) - lead -> booking (web ConvertToBookingDialog)
  static String createReservation(String ndid, String hid) =>
      '/api/v1/reservation/create/$ndid/$hid';
}

// ============================================================
// LEADS
// ============================================================

class analytics {
  analytics._();

  static const String getLeads = '/api/v1/analytics';

  static String updateLead(String id) {
    return '/leads/$id';
  }
}

// ============================================================
// BOOKING
// ============================================================

class BookingApiEndpoint {
  BookingApiEndpoint._();

  static const String getBookings = '/bookings';

  static const String createBooking = '/bookings';
}
// ============================================================
// WHATSAPP
// ============================================================

class WhatsappApiEndpoint {
  WhatsappApiEndpoint._();

  static const String getConversations = '/api/v1/whatsapp/conversations/all';

  static String getMessages(String conversationId) {
    return '/api/v1/whatsapp/conversations/$conversationId/messages';
  }

  static String markAsRead(String conversationId) {
    return '/api/v1/whatsapp/conversations/$conversationId/read';
  }

  static const String getIntegration = '/api/v1/integration/get';

  /// POST ?ndid&hid&popup=true (no auth) -> result.docs.signupUrl (Meta
  /// Embedded Signup; with popup the last page is "connected, close this")
  static const String metaConnect = '/api/v1/whatsapp/meta/connect';

  /// GET ?hid -> result.docs {available, open, deadlineAt, running, active,
  /// contacts, messages, can} · POST ?hid {type: contacts | messages | all}
  static const String coexistenceImport = '/api/v1/whatsapp/coexistence/import';

  /// POST ?hid {type, paused}
  static const String coexistenceImportPause =
      '/api/v1/whatsapp/coexistence/import/pause';

  static const String sandmessages = '/api/v1/whatsapp/messages/send?hid=';
  static const String template = '/api/v1/whatsapp/message/template/get?hid=';
  static const String deltechat = '/api/v1/whatsapp/messages/delete';
  static const String deletWhatsappLeads =
      '/api/v1/whatsapp/conversations?hid=';
  static const String flow = '/api/v1/whatsapp/flow/get?hid=';

  // Chat: who will reply (AI or a team member)
  static String takeOver(String conversationId) =>
      '/api/v1/whatsapp/conversations/$conversationId/takeover';
  static String release(String conversationId) =>
      '/api/v1/whatsapp/conversations/$conversationId/release';

  // Chat: whether an automated flow (form) is running
  static const String flowSession = '/api/v1/whatsapp/flow-session';

  // Settings > WhatsApp tab
  static const String accountDetails =
      '/api/v1/whatsapp/account/connection/details';
  static const String businessProfile = '/api/v1/whatsapp/profile';
  static const String updateBusinessProfile = '/api/v1/whatsapp/profile/update';
  static const String chatbotFlow = '/api/v1/whatsapp/flow';
  static const String billing = '/api/v1/whatsapp/billing';
  static const String billingTransactions =
      '/api/v1/whatsapp/billing/transactions';

  /// POST ?hid= {amount} -> Razorpay order {orderId, amount, currency, keyId}
  static const String billingOrder = '/api/v1/whatsapp/billing/razorpay/order';

  /// POST {razorpay_order_id, razorpay_payment_id, razorpay_signature}
  static const String billingVerify =
      '/api/v1/whatsapp/billing/razorpay/verify';

  // Settings > WhatsApp > Message Templates (form-data, ?hid=)
  static const String createTemplate =
      '/api/v1/whatsapp/message/template/create';
  static String updateTemplate(String id) =>
      '/api/v1/whatsapp/message/template/$id';

  /// DELETE, body {templateName, language}
  static const String deleteTemplate =
      '/api/v1/whatsapp/message/template/delete';

  /// PUT: auto message + notification, ya AI configuration
  static String autoMessageConfig(String phoneNumberId) =>
      '/api/v1/whatsapp/account/$phoneNumberId/automessageConfig/update';

  /// POST {flowName, screens, category} (?hid=)
  static const String createFlow = '/api/v1/whatsapp/flow/create';

  /// To view a photo uploaded in a WhatsApp Flow (chatbot) (?ndid=)
  static String media(String mediaId) => '/api/v1/whatsapp/media/$mediaId';

  /// Upload a carousel card photo (form-data "file") -> result.doc.imageUrl
  static const String imageUpload = '/api/v1/image/upload';
}

/// Drawer > Meta Insights. Base: BaseUrl.production2
class MetaApiEndpoint {
  MetaApiEndpoint._();

  /// GET ?hid=&period=day|week|28_days|90_days -> result.doc
  static const String pageOverview = '/api/v1/meta/page/overview';
}

/// Drawer > Social Media: external portal (opens in the browser)
class SocialMediaLinks {
  SocialMediaLinks._();

  static const String portal = 'https://social.eazotel.com';
  static const String login =
      'https://social.eazotel.com/client/eazotel/clientlogin.do';
}

/// Settings > WhatsApp > Quick Replies. Base: BaseUrl.production2 (?hid=)
class QuickReplyApiEndpoint {
  QuickReplyApiEndpoint._();

  /// GET list, POST create (form-data)
  static const String list = '/api/v1/quick-reply';

  /// PUT update (form-data), DELETE
  static String byId(String id) => '/api/v1/quick-reply/$id';
}

class AnalytisApiEndpoint {
  static const String analytics_data = '/google/analytics-data/';
  static const String traffic_sources = 'google/analytics-traffic-sources/';
  static const analytics_pages = 'google/analytics-pages/';
  static const analytics_conversions = 'google/analytics-conversions/';
  static const analytics_devices = 'google/analytics-devices/';
  static const analytics_geo = 'google/analytics-geo/';
  static const analytics_audience = 'google/analytics-audience/';
}

class CallApiEndpoint {
  static const analytics = '/api/v1/call/analytics';

  // Calls Management list: ?hid=..&page=..&limit=..
  static const getAll = '/api/v1/call/getall';
  static const makeCall = '/api/v1/call/auth/make-call';

  /// GET -> result.doc {level, audience, title, message, alertKey, ...}
  static const balanceAlert = '/api/v1/call/balance-alert';

  /// GET ?fresh=true -> result.doc {connected, config, balance, balanceError, ...}
  static const accountOverview = '/api/v1/call/account/overview';

  // POST: Exotel credentials save (Settings > Integration > Exotel Connect)
  static const connectExotel = '/api/v1/call/auth/connect';

  // PUT: stage / segregation / guestType / priority badalna
  static String updateCall(String id) => '/api/v1/call/update-call/$id';

  // PUT ?hid {phone, name}: name of a caller found nowhere else; every call of
  // that number shows it from now on (web GuestName)
  static const guestName = '/api/v1/call/guest-name';

  // GET: call recording (audio). sid = the call's "sid"
  static String recording(String sid) => '/api/v1/call/recording/$sid';
}

class SubscriptionApiEndpoint {
  SubscriptionApiEndpoint._();

  /// GET /api/v1/subscription/my   (baseUrl: BaseUrl.production2)
  static const String mySubscription = '/api/v1/subscription/my';

  /// GET -> result.data { plans[], apps[] }  (no login needed)
  static const String plans = '/api/v1/subscription/plans';

  /// POST { planId, appIds, validFor, discount, teamCount, teamCost, gst }
  /// -> result.doc { orderId, amount }  (Razorpay order)
  static const String createOrder = '/api/v1/subscription/create-order';

  /// POST { razorpay_payment_id, razorpay_order_id, razorpay_signature,
  ///        validFor, planId, appIds }
  static const String verifyPayment = '/api/v1/subscription/verify-payment';
}

/// Settings > Team Management (base: BaseUrl.production)
class TeamApiEndpoint {
  TeamApiEndpoint._();

  static String createUser(String token) => '/user/create/$token';

  static String editUser(String token) => '/user/edit/$token';

  static String deleteUser(String emailId) => '/user/delete/$emailId';

  // ---- gian-new (BaseUrl.gianNew), answers {success, data} ----

  /// POST {email, resend} -> data.outcome
  static const String welcomeEmail = '/api/v1/team/welcome-email';

  /// GET ?limit&before&member -> data {items, nextCursor}
  static const String activity = '/api/v1/team/activity';

  /// View-only logins: GET list, POST make one
  static const String viewers = '/api/v1/viewers';
  static const String viewersBulk = '/api/v1/viewers/bulk';
  static const String viewerSuggest = '/api/v1/viewers/suggest';
  static String viewer(String id) => '/api/v1/viewers/$id';
  static String viewerResetPassword(String id) =>
      '/api/v1/viewers/$id/reset-password';
}

/// Settings > Notification tab (base: BaseUrl.production2)
class SettingApiEndpoint {
  SettingApiEndpoint._();

  static const String getConfig = '/api/v1/setting/get-config';
  static const String updateConfig = '/api/v1/setting/update-config';
}

/// Settings > Integration tab (base: BaseUrl.production)
class IntegrationApiEndpoint {
  IntegrationApiEndpoint._();

  /// GET `/google/status/<hid>`  -> {"connected": true, "email": "..."}
  static String googleStatus(String hid) => '/google/status/$hid';

  /// GET  /google/gsc-settings/<propertyId>  (base: production)
  static String gscSettings(String propertyId) =>
      '/google/gsc-settings/$propertyId';

  /// POST /google/save-gsc-settings  (base: production)
  static const String saveGscSettings = '/google/save-gsc-settings';

  /// GET  /api/v1/google-ads/auth/google/start?ndid=  (base: production2)
  /// -> {"googleAuthUrl": "https://accounts.google.com/..."}
  static const String googleAdsStart = '/api/v1/google-ads/auth/google/start';
}

/// Settings > Eazbot tab (base: BaseUrl.production)
class EazbotApiEndpoint {
  EazbotApiEndpoint._();

  /// POST ?hid=  -> creates or updates the bot
  static const String create = '/leadeazbot/create';
}

/// Marketing (WhatsApp + Email). Base: BaseUrl.production2
class MarketingApiEndpoint {
  MarketingApiEndpoint._();

  /// GET ?hid=  -> result.docs.campaigns
  static const String whatsappCampaigns = '/api/v1/whatsapp/campaign';

  /// GET ?page=&limit=  -> result.doc {campaign, recipients, pagination}
  static String whatsappCampaignDetail(String id) =>
      '/api/v1/whatsapp/campaign/broadcast/$id';

  /// GET ?hid=&page=&limit=  -> result.doc (list) + result.pagination
  static const String emailRecipients = '/api/v1/email-marketing/recipients';

  /// GET ?hid=&page=&limit=  -> result.doc (list) + result.pagination
  /// POST multipart (create a new campaign)
  static const String emailCampaigns = '/api/v1/email-marketing/campaigns';

  // ---------- WhatsApp: new campaign ----------

  /// POST ?hid=  { campaignName, template, source? }
  static const String whatsappCreateCampaign =
      '/api/v1/whatsapp/campaign/create';

  /// GET ?hid=&source=  -> result.totalUsers (how many people it will reach)
  static const String whatsappCampaignAudience =
      '/api/v1/whatsapp/campaign/users';

  // ---------- Email: recipient batch (who to send to) ----------

  /// POST { hid, leadIds }
  static const String emailBatchLeads =
      '/api/v1/email-marketing/recipient-batches/leads';

  /// POST { hid, search }  (all leads matching the search)
  static const String emailBatchAllLeads =
      '/api/v1/email-marketing/recipient-batches/leads/all';

  /// POST { hid, emails }
  static const String emailBatchManual =
      '/api/v1/email-marketing/recipient-batches/manual';

  // ---------- Email: campaign ----------

  static String emailCampaign(String id) =>
      '/api/v1/email-marketing/campaigns/$id';

  /// GET ?hid=&page=&limit=&status=
  static String emailCampaignRecipients(String id) =>
      '/api/v1/email-marketing/campaigns/$id/recipients';

  /// POST { hid }
  static String emailCampaignSend(String id) =>
      '/api/v1/email-marketing/campaigns/$id/send';

  // ---------- Email: templates ----------

  /// GET ?hid=&page=&limit=&search=   POST { hid, name, subject, html ... }
  static const String emailTemplates = '/api/v1/email-marketing/templates';

  /// PATCH / DELETE ?hid=
  static String emailTemplate(String id) =>
      '/api/v1/email-marketing/templates/$id';

  /// POST ?hid=  { prompt, tone, brandName, ... }  (AI, 20-60 sec)
  static const String emailTemplateGenerate =
      '/api/v1/email-marketing/templates/generate';

  // ---------- Email: delivery, test, footer, sender mailbox ----------

  /// GET ?hid= -> result {status, pauseReason, stuck, pending, failedRetryable, failedPermanent, canRetry}
  static String emailCampaignDelivery(String id) =>
      '/api/v1/email-marketing/campaigns/$id/delivery';

  /// POST ?hid= {hid} -> result.total (failed + unsent sent again)
  static String emailCampaignRetry(String id) =>
      '/api/v1/email-marketing/campaigns/$id/retry';

  /// POST ?hid= {hid} -> result {campaignId, status: stopping | paused}
  /// (Start = emailCampaignSend: only pending / held recipients go out)
  static String emailCampaignStop(String id) =>
      '/api/v1/email-marketing/campaigns/$id/stop';

  /// POST ?hid= {hid} -> result {campaignId, undone, restore} (only while
  /// "scheduled", the few minutes before a new campaign starts; 409 after)
  static String emailCampaignUndo(String id) =>
      '/api/v1/email-marketing/campaigns/$id/undo';

  /// POST ?hid= {hid} -> result {campaignId, status: sending} (skips the wait)
  static String emailCampaignSendNow(String id) =>
      '/api/v1/email-marketing/campaigns/$id/send-now';

  /// GET ?hid= -> result {status, sender, usage, live[], lastReply, lastProblem,
  /// replies[50], repliesSource, repliesNextBefore, replyCounts, pausedCampaigns, note}
  static const String emailQuota = '/api/v1/email-marketing/quota';

  /// GET ?hid=&before=(iso time)&source=event|recipient -> result {items, hasMore, nextBefore}
  static const String emailQuotaReplies =
      '/api/v1/email-marketing/quota/replies';

  /// POST ?hid= {to[], subject, html, text, fromName, replyTo}
  static const String emailTest = '/api/v1/email-marketing/campaigns/test';

  /// GET ?hid=&hotelName= | PUT ?hid= {footer} | DELETE ?hid=
  static const String emailFooter = '/api/v1/email-marketing/footer';

  /// POST ?hid= {html, previewText, hotelName, footer?} -> result.html
  static const String emailRender = '/api/v1/email-marketing/render';

  /// GET ?hid= -> result {mailbox, ses, active, presets} | PUT | DELETE
  static const String senderMailbox = '/api/v1/email-marketing/sender-mailbox';

  /// Amazon SES sender. POST {hid, kind, domain?, fromEmail, displayName?}
  /// | PUT {fromEmail?, displayName?} | DELETE ?hid -> result {ses} / {removed}
  static const String senderMailboxSes =
      '/api/v1/email-marketing/sender-mailbox/ses';

  /// POST ?hid {hid} -> result {ses} (asks Amazon if it is verified yet)
  static const String senderMailboxSesCheck =
      '/api/v1/email-marketing/sender-mailbox/ses/check';

  /// GET ?hid=&email= -> result.detected
  static const String senderMailboxDetect =
      '/api/v1/email-marketing/sender-mailbox/detect';

  /// POST ?hid= {to?} -> result.to
  static const String senderMailboxTest =
      '/api/v1/email-marketing/sender-mailbox/test';
}

/// Google Ads Insights (drawer). Base: BaseUrl.production2
class GoogleAdsApiEndpoint {
  GoogleAdsApiEndpoint._();

  /// Pulls fresh data from Google into the DB (?startDate=&endDate=&targetAccountId=)
  static const String sync = '/api/v1/google-ads/sync';
  static const String accounts = '/api/v1/google-ads/accounts';
  static String campaigns(String accountId) =>
      '/api/v1/google-ads/campaigns/$accountId';
  static String adGroups(String campaignId) =>
      '/api/v1/google-ads/adgroups/$campaignId';
  static String ads(String adGroupId) => '/api/v1/google-ads/ads/$adGroupId';

  /// ?level=account|campaign|ad&startDate=&endDate=
  static String summary(String entityId) =>
      '/api/v1/google-ads/metrics/summary/$entityId';
  static String devices(String entityId) =>
      '/api/v1/google-ads/metrics/devices/$entityId';
}

/// SEO (drawer > SEO > Local Seo / Website Seo). Base: BaseUrl.production2
/// No hid needed; the user is identified from the token.
class SeoApiEndpoint {
  SeoApiEndpoint._();

  static const String _base = '/api/v1/seo/seo-intelligence';

  /// GET: all keywords + local config + geo grid + trend
  static const String intelligence = _base;

  /// GET: credits (balance) + pricing
  static const String tokens = '$_base/tokens';

  // ---------- Local SEO ----------

  /// POST {keywords, selfDomain, selfHotelName}
  static const String track = '$_base/track';

  /// POST {businessType, city, district, state}
  static const String suggestKeywords = '$_base/suggest-keywords';

  /// POST {businessName, lat, lng, radiusKm, city, district, ...}
  static const String onboarding = '$_base/onboarding';

  /// POST {} (scan the map coverage again)
  static const String triggerGridScan = '$_base/trigger-grid-scan';

  /// POST {radiusKm}
  static const String updateRadius = '$_base/update-radius';

  /// POST {keyword}
  static const String updateGridKeyword = '$_base/update-grid-keyword';

  // ---------- Website SEO ----------

  /// POST {websiteUrl} (only once, cannot be changed)
  static const String setWebsite = '$_base/set-website';

  /// POST {country}
  static const String updateWebsiteCountry = '$_base/update-website-country';

  /// POST {keywords}
  static const String trackLink = '$_base/track-link';

  // ---------- Both ----------

  /// POST {keyword}
  static const String refreshKeyword = '$_base/refresh-keyword';

  /// DELETE
  static String untrack(String keyword) =>
      '$_base/${Uri.encodeComponent(keyword)}';
}

// ============================================================
// ONBOARDING (new account, no hotel yet) - like the web OnboardingForm
// ============================================================

class OnboardingApiEndpoint {
  OnboardingApiEndpoint._();

  /// POST (BaseUrl.production). The token goes in the body.
  /// Creates the hotel profile + website + first location.
  /// -> { Status, hId, Message }
  static const String createWebsite = '/eazotel/createwebsite';

  /// POST { propertyDetails } (BaseUrl.production2, Bearer)
  /// Starts the 14-day free trial. Returns 409 if already done.
  static const String complete = '/api/v1/onboarding';

  /// Country / state / city lists (the web uses the same)
  static const String placesUrl =
      'https://countriesnow.space/api/v0.1/countries';
}

// ============================================================
// CONTACTS (BaseUrl.production, Bearer token) - like the web Contacts page
// ============================================================

class ContactsApiEndpoint {
  ContactsApiEndpoint._();

  /// GET -> { Data: [contact] }.  POST { name, email, phone, added_from }
  static const String contacts = '/contact';

  /// PUT { name, email, phone, added_from } / DELETE
  static String contact(String id) => '/contact/${Uri.encodeComponent(id)}';
}

// ============================================================
// BOOKING ENGINE (BaseUrl.production). These APIs take the login token in
// the URL or the body, not in the Authorization header.
// ============================================================

class BookingEngineApiEndpoint {
  BookingEngineApiEndpoint._();

  // ---------- Rooms ----------
  /// GET -> { Status, data: [room] }
  static String rooms(String token, String hid) => '/room/$token/$hid';

  /// POST { hId, roomType, roomName, ... } -> { message, status }
  static String createRoom(String token) => '/room/create/$token';

  /// POST { token, hId } -> { message, status }
  static String deleteRoom(String roomType) => '/room/delete/$roomType';

  /// POST { token, image: base64 } -> { Image: url }
  static const String uploadImage = '/upload/file/image';

  // ---------- Inventory / prices (one week) ----------
  static String inventory(String token, String hid) =>
      '/inventory/getinventory/all/$token/$hid';

  /// POST { date, operation: next | prev }
  static String inventoryNextPrev(String token, String hid) =>
      '/inventory/getinventory/all/nextprev/$token/$hid';

  static String prices(String token, String hid) =>
      '/price/getprice/all/$token/$hid';

  /// POST { date, operation, hId }
  static String pricesNextPrev(String token) =>
      '/price/getprice/all/nextprev/$token';

  /// POST { token, hId, bulkinventory: { roomTypeId: { date: value } } }
  static const String saveInventory = '/inventory/update/bulk/inventory';

  /// POST { token, hId, bulkprice: { roomTypeId: { date: value } } }
  static const String savePrices = '/price/update/bulkprice';

  // ---------- Price (meal) packages ----------
  static String mealPackages(String token, String hid) =>
      '/mpackage/packages/$token/$hid';
  static const String createMealPackage = '/mpackage/packages/create';
  static const String deleteMealPackage = '/mpackage/packages/delete';

  // ---------- Ads packages ----------
  static String adPackages(String token, String hid) =>
      '/rpackage/ad/packages/$token/$hid';
  static const String createAdPackage = '/rpackage/ad/packages/create';
  static const String deleteAdPackage = '/rpackage/ad/packages/delete';

  // ---------- Customization ----------
  static String engineDetails(String token, String hid) =>
      '/booking/getengine/$token/$hid';

  /// POST { Token, hId, BackgroundColor, BoardColor, ButtonColor }
  static const String saveEngineColors = '/cms/edit/engine/colors';
}

// ============================================================
// FRONT OFFICE - like the web Reservation Desk / Front Desk / GRM pages.
// Bookings + front desk: BaseUrl.production, login token in the URL or
// body (no Authorization header). Guest requests: BaseUrl.grm.
// ============================================================

class FrontOfficeApiEndpoint {
  FrontOfficeApiEndpoint._();

  // ---------- Reservation desk ----------
  /// GET -> { Status, Details: [booking] }
  static String bookings(String token, String hid) =>
      '/booking/bookings/$token/$hid';

  /// POST { hId, token, checkIn, checkOut } (booking date range)
  static const String filterByDates = '/booking/filter/dates';

  /// POST { hId, token, bookingId }
  static const String filterByBookingId = '/booking/filter/bookingid';

  /// POST { hId, token }. status: 1 = Pay at Hotel, 2 = Advanced, 3 = Success
  /// -> { Status, Bookings: [booking] }
  static String filterByPayment(String status) =>
      '/booking/filter/payment/$status';

  // ---------- Front desk (all POST { token, hId, ... }) ----------
  /// { roomNumber, Message, start, end }
  static const String addMaintenance = '/frontdesk/add-maintenance';

  /// { oldroomNumber, oldstart, oldend, newroomNumber, newstart, newend, Message }
  static const String updateMaintenance = '/frontdesk/update-maintenance';

  /// { roomNumber, Message, start, end }
  static const String deleteMaintenance = '/frontdesk/delete-maintenance';

  /// { bookingId, oldroomNumber, oldstart, oldend, newroomNumber, newstart, newend }
  static const String moveBooking = '/frontdesk/update-booking';

  // ---------- Guest requests (BaseUrl.grm) ----------
  /// POST { ndid, hid } -> { data: [request] }
  static const String guestRequests = '/api/getrequest';

  /// Guest request page that the QR code opens (on BaseUrl.grmSite)
  static String grmPage(String ndid, String hid) => '/home/?id=$ndid&hid=$hid';
}

// ============================================================
// CMS (website content)  - base: BaseUrl.production
// Every save is a POST with { token, hid, ...fields } in the body.
// ============================================================

class CmsApiEndpoint {
  CmsApiEndpoint._();

  /// GET -> { Status, Hotels: { hid: {...} }, Newsletter } (or null)
  static String websiteData(String token) => '/cms/get/navbar?id=$token';

  /// { operation: append | remove, question, answer, index }
  static const String faq = '/cms/operation/Faq';

  /// { operation: append, Heading, Text, Image, Date, Time, Location, BookingUrl }
  /// | { operation: pop, index }
  static const String events = '/cms/operation/Events';

  /// { offer: [...] } replaces the whole list
  static const String offers = '/cms/edit/offers';

  /// { Privacy, Cancellation, TermsServices } all three together
  static const String policies = '/cms/edit/termsandconditions';

  /// { operation: append, Heading, Slug, Text, Image }
  static const String addBlog = '/cms/add/blog';

  /// { operation: append | remove, category, imageurl }
  static const String galleryImage = '/cms/edit/Gallery/Images';

  static const String socialLinks = '/cms/edit/sociallinks';
  static const String footer = '/cms/edit/footer';

  /// Wants "Token" with a capital T
  static const String trackingCodes = '/cms/post/reviewsection';

  /// { token, image: base64 } -> { Image: url, Status }
  static const String uploadImage = '/upload/file/image';
}

// ============================================================
// ASK EAZOTEL AI  (production2, web services/chatbot.service.js)
// ============================================================
class AiChatApiEndpoint {
  AiChatApiEndpoint._();

  /// POST {message, conversationId?, clientMessageId?, hid}
  /// -> data {answer, conversationId, conversation, userMessage, assistantMessage, sources}
  static const String chat = '/api/v1/chatbot/chat';

  /// GET ?search=&limit= -> data [conversation] | POST {title?}
  static const String conversations = '/api/v1/chatbot/conversations';

  /// GET -> data {_id, title, messages[]} | PATCH {title} / {pinned} | DELETE
  static String conversation(String id) =>
      '/api/v1/chatbot/conversations/${Uri.encodeComponent(id)}';
}

// ============================================================
// PUSH (FCM, production2, gian src/routes/fcm.route.ts)
// ============================================================
class PushApiEndpoint {
  PushApiEndpoint._();

  /// POST {fcmToken, deviceId, platform, email, ndid, osVersion, appVersion,
  /// permission} = save / update this phone (upsert by deviceId).
  /// DELETE {deviceId, fcmToken} = logout
  static const String device = '/api/v1/fcm/device';

  /// POST {title?, body?, kind?} -> push to all phones of the logged-in user
  static const String test = '/api/v1/fcm/test';

  // Owner only (gian PUSH_ADMIN_EMAILS): "Send notification" page.
  // Answers {success, result} / {success: false, code, message}.

  /// GET -> {allowed}
  static const String broadcastAccess = '/api/v1/fcm/broadcast/access';

  /// GET -> {users: [{email, name, ndid, hotelName, devices, platforms,
  /// appVersion, lastSeenAt}], devices}
  static const String broadcastAudience = '/api/v1/fcm/broadcast/audience';

  /// POST {title, body, imageUrl?, url?, audience: all|users, emails?}
  /// -> {broadcast}
  static const String broadcastSend = '/api/v1/fcm/broadcast/send';

  /// GET ?limit -> {items}
  static const String broadcastHistory = '/api/v1/fcm/broadcast/history';
}

// ============================================================
// PAYMENT GATEWAY (production; the token goes in the body, no auth header)
// ============================================================
class PaymentGatewayEndpoint {
  PaymentGatewayEndpoint._();

  /// {token, hId, skip} -> {status, Details: {items: []}}
  static const String payments = '/razorpay/v1/payments';

  /// {token, hId, orderid} -> {status, Details}
  static const String findOrder = '/razorpay/v1/filtered/orders';

  /// {token, hId, payid} -> {status, Details}
  static const String findPayment = '/razorpay/v1/filtered/payments';

  /// {Token, hId, type, API_KEY, SECRET_KEY}
  static const String saveKeys = '/razorpay/edit/gateway';
}

// ============================================================
// GLOBAL SEARCH (production2, gian routes/search.routes.ts)
// ============================================================
class GbpApiEndpoint {
  GbpApiEndpoint._();

  static const String _base = '/api/v1/seo';

  /// GET -> data: [location]
  static const String locations = '$_base/locations';

  /// POST: brings the Google accounts' listings into gian
  static const String syncAccounts = '$_base/sync/accounts';

  /// GET -> { googleAuthUrl } (no login header)
  static String connect(String ndid) =>
      '$_base/oauth/start?ndid=${Uri.encodeQueryComponent(ndid)}';

  /// GET -> data: [review], pagination {total, totalPages}
  static String reviews(
    String locationId,
    String filter,
    int page,
    int limit,
  ) =>
      '$_base/locations/${Uri.encodeComponent(locationId)}/reviews'
      '?filter=$filter&page=$page&limit=$limit';

  /// POST: newest reviews from Google
  static String syncReviews(String locationId) =>
      '$_base/locations/${Uri.encodeComponent(locationId)}/reviews/sync';

  /// POST -> data {aiReply}
  static String generateReply(String reviewId) =>
      '$_base/reviews/${Uri.encodeComponent(reviewId)}/generate-reply';

  /// POST {replyText}: posts on Google
  static String postReply(String reviewId) =>
      '$_base/reviews/${Uri.encodeComponent(reviewId)}/approve-reply';

  /// GET / PATCH -> data {autoReplyEnabled, autoReplyMinStars, autoReplyTone,
  /// autoReplySignature}
  static String autopilot(String locationId) =>
      '$_base/locations/${Uri.encodeComponent(locationId)}/autopilot';
}

class SearchApiEndpoint {
  SearchApiEndpoint._();

  /// GET ?q=..&limit=.. -> result.data {totalMatches, modulesMatched, results[]}
  /// (hid in the path; as a query param the server ignores it)
  static String search(String hid) =>
      '/api/v1/search/${Uri.encodeComponent(hid)}';
}

// ============================================================
// NOTIFICATION CENTRE (production2, gian routes/inAppNotification.route.ts)
// Same API as the web navbar bell. Every call takes ?hid=
// ============================================================
class NotificationApiEndpoint {
  NotificationApiEndpoint._();

  /// GET ?hid&status=all|unread&category&cursor&limit
  /// -> result {docs[], nextCursor, hasMore}
  /// DELETE {ids} = remove for this user
  static const String list = '/api/v1/notifications';

  /// GET ?hid -> result {total, byCategory}
  static const String unreadCount = '/api/v1/notifications/unread-count';

  /// PATCH {ids}
  static const String read = '/api/v1/notifications/read';

  /// PATCH ?category
  static const String readAll = '/api/v1/notifications/read-all';

  static String unread(String id) =>
      '/api/v1/notifications/${Uri.encodeComponent(id)}/unread';
}

// ============================================================
// AI ASSISTANT (production2): Knowledge base + AI training
// Web: redux/api/knowledgeBaseApi.js, redux/api/aiTrainingApi.js
// Node APIs answer errors as { error, details? }
// ============================================================
class AiAssistantApiEndpoint {
  AiAssistantApiEndpoint._();

  // ---------- Knowledge base ----------

  /// GET ?hid&ndid -> {items[]} · GET ?url -> {knowledgeBase} (404 = none)
  /// POST body = the KB -> {knowledgeBase}
  static const String knowledgeBases = '/api/v1/knowledgebase';

  /// GET / PUT / DELETE -> {knowledgeBase} / {success}
  static String knowledgeBase(String id) =>
      '/api/v1/knowledgebase/${Uri.encodeComponent(id)}';

  /// POST {website_url, client_name, hid, ndid} or form-data with pdf_file +
  /// images. Can take minutes.
  static const String generate = '/api/v1/kb-generator/generate';

  /// POST form-data "file" -> {url | location}
  static const String upload = '/api/v1/uploads';

  // ---------- AI training ----------

  /// Chat (WhatsApp + website) rules: GET ?hid&ndid -> {items[]}, POST
  static const String chatRules = '/api/v1/ai-instructions';

  /// Voice (phone) rules, same shape as chat rules
  static const String voiceRules = '/api/v1/voice-instructions';

  /// GET ?hid&ndid -> {settings {voiceEnabled, whatsappIntegrationEnabled,
  /// defaultMessage}} · PATCH ?hid
  static const String voiceSettings = '/api/v1/voice-instructions/settings';

  /// GET ?hid&ndid&status=pending -> {items[]}
  static const String feedback = '/api/v1/ai-feedback';

  static String feedbackApprove(String id) =>
      '/api/v1/ai-feedback/${Uri.encodeComponent(id)}/approve';

  static String feedbackReject(String id) =>
      '/api/v1/ai-feedback/${Uri.encodeComponent(id)}/reject';
}

// ============================================================
// AI CREDITS WALLET (production2, gian routes/aiCredits.route.ts)
// Web: redux/api/aiCreditsApi.js. Every answer is in `result`.
// ============================================================
class AiWalletApiEndpoint {
  AiWalletApiEndpoint._();

  static const String _base = '/api/v1/ai-credits';

  /// GET -> result {wallet, thresholds {low, critical}, packages[]}
  static const String wallet = '$_base/wallet';

  /// GET ?page&limit&type -> result {items[], pagination}
  static const String transactions = '$_base/transactions';

  /// POST {packageId} -> result {orderId, amount (paise), currency, keyId,
  /// credits, packageName}
  static const String recharge = '$_base/recharge';

  /// POST {razorpay_order_id, razorpay_payment_id, razorpay_signature}
  /// -> result {credited, pending, alreadyProcessed, credits}
  static const String rechargeVerify = '$_base/recharge/verify';
}

/// Instagram DMs live chat (production2, gian `/api/v1/instagram`).
/// Answers in `result`; web reference: redux/api/instagramApi.js
class InstagramApiEndpoint {
  InstagramApiEndpoint._();

  static const String _base = '/api/v1/instagram';

  /// GET ?hid -> result.accounts
  static String accounts(String hid) => '$_base/accounts?hid=$hid';

  /// GET ?hid -> result.conversations
  static String conversations(String hid) => '$_base/conversations?hid=$hid';

  /// GET -> result.messages | POST text / file / mediaUrl / sticker
  static String messages(String conversationId) =>
      '$_base/conversations/$conversationId/messages';

  /// PATCH (unread_count = 0, "Seen" on Instagram)
  static String read(String conversationId) =>
      '$_base/conversations/$conversationId/read';

  /// PATCH {mode: AI | HUMAN} -> result.handling
  static String handling(String conversationId) =>
      '$_base/conversations/$conversationId/handling';

  /// POST {react: true | false} -> result.myReaction
  static String react(String messageId) => '$_base/messages/$messageId/react';

  /// GET ?hid -> result.config.enabled (Instagram AI agent on / off)
  static String aiAgent(String hid) => '/api/v1/ai-agents/instagram?hid=$hid';

  /// POST ?hid -> result.results (subscribes the Pages to DM webhooks)
  static String subscribe(String hid) => '$_base/subscribe?hid=$hid';

  /// GET ?hid -> result (what is connected, webhook fields, permissions)
  static String debug(String hid) => '$_base/debug?hid=$hid';

  /// GET ?ndid&hid (no auth) -> result.docs.authUrl: Facebook login that
  /// saves the Pages + their Instagram accounts (same as Meta lead ads)
  static String metaStart(String ndid, String hid) =>
      '/api/v1/auth/meta/start?ndid=$ndid&hid=$hid&app=1';
}

// ============================================================
// TRADE DIRECTORY  (gian-new BaseUrl.gianNew, answers {success, data};
// web redux/api/tradeDirectoryApi.js). Email outreach goes through gian
// (production2) like any email campaign: emailTradePreview / emailTradeBatch.
// ============================================================

class TradeDirectoryApiEndpoint {
  TradeDirectoryApiEndpoint._();

  static const String _base = '/api/v1/trade-directory';

  /// GET -> {status: none|pending|approved|rejected|revoked, requestedAt}
  static const String access = '$_base/access';

  /// POST {note?} -> access
  static const String accessRequest = '$_base/access/request';

  /// GET -> [{key, label, color, icon, sortOrder}]
  static const String categories = '$_base/categories';

  /// GET ?pool&segment&state&city&reach&search&limit&after&hidden ->
  /// {items, nextCursor, total}; POST (own contact) -> {result, partner}
  static const String partners = '$_base/partners';

  /// PATCH own contact
  static String partner(String id) => '$_base/partners/$id';

  /// GET ?pool -> {total, segments, states, cities, reach}
  static const String facets = '$_base/facets';

  /// POST {ids} -> {hidden} / {shown} / {deleted}
  static const String hide = '$_base/partners/hide';
  static const String unhide = '$_base/partners/unhide';
  static const String bulkDelete = '$_base/partners/bulk-delete';

  /// POST {kind: file|link, fileName, url, expectedRows} -> import job
  static const String imports = '$_base/imports';

  /// POST {headers, rows, last} -> import job (live counts)
  static String importRows(String id) => '$_base/imports/$id/rows';

  /// GET -> import job
  static String importJob(String id) => '$_base/imports/$id';

  /// POST -> import job
  static String importCancel(String id) => '$_base/imports/$id/cancel';

  /// POST {hid, pool, segments?, ids?, state?, city?, search?} (gian) ->
  /// result.doc {reachable, capped}
  static const String emailTradePreview =
      '/api/v1/email-marketing/trade/preview';

  /// same body -> result.doc {recipientBatchId, count, label, undeliverableCount}
  static const String emailTradeBatch =
      '/api/v1/email-marketing/recipient-batches/trade';
}
