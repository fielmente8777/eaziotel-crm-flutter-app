import 'package:eazotel/features/google_reviews/models/google_review_models.dart';
import 'package:eazotel/features/google_reviews/screen/widgets/google_review_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('models', () {
    test('location: address, rating, missing values', () {
      final location = GbpLocation.fromJson({
        'locationId': 'locations/1',
        'locationName': 'Corbett The Grand',
        'address': {
          'locality': 'Ramnagar',
          'administrativeArea': 'Uttarakhand',
        },
        'averageRating': 4.56,
        'totalReviewCount': 12,
      });
      expect(location.place, 'Ramnagar, Uttarakhand');
      expect(location.ratingLabel, '4.6');
      expect(location.reviewsLabel, '12');

      final empty = GbpLocation.fromJson({'locationId': 'locations/2'});
      expect(empty.place, '');
      expect(empty.ratingLabel, '–');
      expect(empty.reviewsLabel, '–');
    });

    test('review: stars from words, needs care only without a reply', () {
      final low = GbpReview.fromJson({
        'reviewId': 'accounts/1/locations/1/reviews/a',
        'starRating': 'TWO',
        'comment': 'Room was cold',
        'hasReply': false,
      });
      expect(low.stars, 2);
      expect(low.reviewerName, 'Google user');
      expect(low.needsCare, isTrue);

      final replied = low.withReply('Sorry about that');
      expect(replied.hasReply, isTrue);
      expect(replied.replyComment, 'Sorry about that');
      expect(replied.needsCare, isFalse);
      expect(replied.aiReplyDraft, '');

      final high = GbpReview.fromJson({'reviewId': 'b', 'starRating': 'FIVE'});
      expect(high.stars, 5);
      expect(high.needsCare, isFalse);
    });

    test('page: reviews and paging, bad body gives an empty page', () {
      final page = GbpReviewPage.fromJson({
        'data': [
          {'reviewId': 'a', 'starRating': 'FOUR'},
          {'starRating': 'ONE'},
        ],
        'pagination': {'total': 21, 'totalPages': 2},
      });
      expect(page.reviews.length, 1);
      expect(page.total, 21);
      expect(page.totalPages, 2);

      expect(GbpReviewPage.fromJson(null).reviews, isEmpty);
    });

    test('autopilot: web defaults, merged keeps the other fields', () {
      final config = GbpAutopilot.fromJson(const {});
      expect(config.enabled, isFalse);
      expect(config.minStars, 4);
      expect(config.tone, 'professional');

      final changed = config.merged({'autoReplyMinStars': 5});
      expect(changed.minStars, 5);
      expect(changed.tone, 'professional');
    });
  });

  group('card', () {
    Future<void> pump(
      WidgetTester tester,
      GbpReview review, {
      VoidCallback? onAi,
      VoidCallback? onMyself,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GoogleReviewCard(
              review: review,
              onWriteWithAi: onAi ?? () {},
              onWriteMyself: onMyself ?? () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('no reply: both ways to write, needs care on low stars', (
      tester,
    ) async {
      var ai = 0;
      var myself = 0;
      await pump(
        tester,
        const GbpReview(reviewId: 'a', reviewerName: 'Asha', stars: 2),
        onAi: () => ai++,
        onMyself: () => myself++,
      );

      expect(find.text('Needs care'), findsOneWidget);
      expect(find.text('Rating only, no comment.'), findsOneWidget);

      await tester.tap(find.text('Write reply with AI'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Write myself'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(ai, 1);
      expect(myself, 1);
    });

    testWidgets('saved draft: only Continue draft', (tester) async {
      await pump(
        tester,
        const GbpReview(
          reviewId: 'a',
          reviewerName: 'Asha',
          stars: 5,
          aiReplyDraft: 'Thank you',
        ),
      );
      expect(find.text('Continue draft'), findsOneWidget);
      expect(find.text('Write reply with AI'), findsNothing);
    });

    testWidgets('replied: the reply and the autopilot badge, no buttons', (
      tester,
    ) async {
      await pump(
        tester,
        const GbpReview(
          reviewId: 'a',
          reviewerName: 'Asha',
          stars: 5,
          hasReply: true,
          replyComment: 'Thank you',
          isAutoReplied: true,
        ),
      );
      expect(find.text('Your reply'), findsOneWidget);
      expect(find.text('Autopilot'), findsOneWidget);
      expect(find.text('Thank you'), findsOneWidget);
      expect(find.text('Write reply with AI'), findsNothing);
    });
  });
}
