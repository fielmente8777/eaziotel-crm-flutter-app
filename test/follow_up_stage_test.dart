import 'package:eazotel/common/utils/follow_up_stage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isFollowUpStage matches every spelling, nothing else', () {
    for (final s in ['Follow Up', 'Follow up', 'follow-up', 'FollowUp']) {
      expect(isFollowUpStage(s), true, reason: s);
    }
    for (final s in ['Open', 'Contacted', 'Follow', '']) {
      expect(isFollowUpStage(s), false, reason: s);
    }
  });
}
