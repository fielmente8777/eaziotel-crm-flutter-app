// View-only sign-in: gateway URLs + Login ID rules (web viewerAccess.js / viewerRules.js)
import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:eazotel/core/viewer/viewer_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nexon / gian go through the gateway, others as is', () {
    const gw = '${BaseUrl.gianNew}/api/v1/viewer/proxy';
    expect(
      ViewerSession.url(BaseUrl.production, '/eazotel/getuser/abc'),
      '$gw/core/eazotel/getuser/abc',
    );
    expect(
      ViewerSession.url(BaseUrl.production2, '/api/v1/leads/get?hid=1'),
      '$gw/node/api/v1/leads/get?hid=1',
    );
    expect(
      ViewerSession.url(BaseUrl.gianNew, '/api/v1/viewer/me'),
      '${BaseUrl.gianNew}/api/v1/viewer/me',
    );
  });

  test('Login ID kinds', () {
    expect(ViewerSession.isViewerLoginId('spectra.northwellness'), isTrue);
    expect(ViewerSession.isViewerLoginId('sarthak2@eazotel.com'), isFalse);
    expect(ViewerSession.shouldTryAfter('sarthak2@eazotel.com'), isTrue);
    expect(ViewerSession.isViewOnlyRefusal('{"code":"VIEW_ONLY"}'), isTrue);
  });
}
