import 'package:eazotel/core/viewer/viewer_session.dart';
// ============================================================
// APP ACCESS  (web: components/Sidebar/hooks/useSidebarItems.js)
// What the signed-in user may open at the selected location.
//   owner / admin       -> everything
//   team member         -> only areas the admin turned on for this location
//   no scope saved here -> everything (same as web)
// Read inside Obx: it follows the user and the selected hotel.
// ============================================================

import 'package:eazotel/features/dashboard_screen/controllers/dashboard_api_controller.dart';
import 'package:get/get.dart';

/// Menu areas and their accessScope key (web accessScopeMap)
enum AppArea {
  whatsapp('whatsapp'),
  leads('enquiriesManagement'),
  calls('humanResourceManagement'),
  seo('seoManager'),
  bookingEngine('bookingEngine'),
  reservationDesk('booking_engine'),
  frontDesk('frontDesk'),
  grm('grm'),
  cms('cms'),
  socialMedia('social_media'),
  googleAnalytics('analyticsandreporting'),
  metaInsights('analyticsandreporting'),
  googleAds('googleadsinsights'),
  paymentGateway('gatewayManager');

  const AppArea(this.scopeKey);

  final String scopeKey;
}

class AppAccess {
  AppAccess._();

  static bool can(AppArea area) {
    // view-only login: GRM isn't served by the gateway, payment keys are
    // read with a POST (refused); the rest follows the access it was given
    if (ViewerSession.active &&
        (area == AppArea.grm || area == AppArea.paymentGateway)) {
      return false;
    }
    if (!Get.isRegistered<DashboardController>()) return true;
    final dashboard = Get.find<DashboardController>();
    final user = dashboard.authUser.value;
    final hid = dashboard.selectedHotelId.value;
    // still loading: show, like web before authUser arrives
    if (user == null) return true;
    return user.can(area.scopeKey, hid);
  }
}
