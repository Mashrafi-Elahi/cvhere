import 'package:flutter_test/flutter_test.dart';
import 'package:resume_me/src/models/referral_reward.dart';

void main() {
  test('referral rewards use the promised CV View Insights ladder', () {
    expect(
      ReferralReward.values
          .map((ReferralReward reward) => (
                reward.verifiedReferrals,
                reward.accessLabel,
              ))
          .toList(),
      <(int, String)>[
        (5, '6 months free'),
        (8, '1 year free'),
        (10, '3 years free'),
      ],
    );
  });

  test('unlocked and next rewards stay consistent at every boundary', () {
    expect(ReferralReward.unlockedFor(0), isNull);
    expect(ReferralReward.nextFor(0), ReferralReward.sixMonths);
    expect(ReferralReward.unlockedFor(1), isNull);
    expect(ReferralReward.nextFor(1), ReferralReward.sixMonths);
    expect(ReferralReward.unlockedFor(5), ReferralReward.sixMonths);
    expect(ReferralReward.nextFor(5), ReferralReward.oneYear);
    expect(ReferralReward.unlockedFor(8), ReferralReward.oneYear);
    expect(ReferralReward.nextFor(8), ReferralReward.threeYears);
    expect(ReferralReward.unlockedFor(10), ReferralReward.threeYears);
    expect(ReferralReward.nextFor(10), isNull);
  });
}
