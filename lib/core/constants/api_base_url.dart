class BaseUrl {
  BaseUrl._();

  static const String production = 'https://nexon.eazotel.com';

  //ond url

  // static const String production =
  //     'https://nexon-0l4r.onrender.com';

  static const String production2 = 'https://gian-1eve.onrender.com';
  // static const String production2 = 'http://localhost:8000';

  static const String socketUrl = 'wss://gian-1eve.onrender.com';
  // static const String socketUrl = 'ws://localhost:8000';

  /// gian-new (web API_URLS.app): team activity, view-only logins
  static const String gianNew = 'https://gn.eazotel.com';

  /// Where a view-only login signs in (web ViewerLogins SIGN_IN_URL)
  static const String dashboardSite = 'https://dashboard.eazotel.com';

  /// Zoho billing portal (web BILLING_PORTAL_URL) - "Manage billing"
  static const String billingPortal =
      'https://accounts.eazotel.com/portal/eazoteltechnologiespvtltd/signin';

  /// Guest request (GRM) backend and the guest-facing GRM site
  static const String grm = 'https://hmsbackend-7pyp.onrender.com';
  static const String grmSite = 'https://grm.eazotel.com';

  // Google Authentication API
  static const String googleAuthUrl = '$production/user/googleauth';
}
