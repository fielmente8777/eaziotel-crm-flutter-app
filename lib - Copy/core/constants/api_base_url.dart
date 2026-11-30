class BaseUrl {
  BaseUrl._();

  static const String production = 'https://nexon.eazotel.com';

  //ond url

  // static const String production =
  //     'https://nexon-0l4r.onrender.com';

  // static const String production2 = 'https://gian-1eve.onrender.com';
  static const String production2 = 'http://localhost:8001';

  static const String socketUrl = 'wss://gian-1eve.onrender.com';
  // static const String socketUrl = 'ws://localhost:8000';

  /// Zoho billing portal (web BILLING_PORTAL_URL) - "Manage billing"
  static const String billingPortal =
      'https://accounts.eazotel.com/portal/eazoteltechnologiespvtltd/signin';

  /// Guest request (GRM) backend and the guest-facing GRM site
  static const String grm = 'https://hmsbackend-7pyp.onrender.com';
  static const String grmSite = 'https://grm.eazotel.com';

  // Google Authentication API
  static const String googleAuthUrl = '$production/user/googleauth';
}
