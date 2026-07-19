enum ReferralReward {
  sixMonths(verifiedReferrals: 5, accessLabel: '6 months free'),
  oneYear(verifiedReferrals: 8, accessLabel: '1 year free'),
  threeYears(verifiedReferrals: 10, accessLabel: '3 years free');

  const ReferralReward({
    required this.verifiedReferrals,
    required this.accessLabel,
  });

  final int verifiedReferrals;
  final String accessLabel;

  static ReferralReward? unlockedFor(int verifiedCount) {
    for (final ReferralReward reward in values.reversed) {
      if (verifiedCount >= reward.verifiedReferrals) return reward;
    }
    return null;
  }

  static ReferralReward? nextFor(int verifiedCount) {
    for (final ReferralReward reward in values) {
      if (verifiedCount < reward.verifiedReferrals) return reward;
    }
    return null;
  }
}
