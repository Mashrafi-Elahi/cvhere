import 'host_models.dart';

abstract interface class HostingBackend {
  bool get isConfigured;
  AccountIdentity? get currentAccount;
  Stream<AccountIdentity?> get authChanges;

  Future<void> initialize();

  Future<AccountIdentity> signUp({
    required String email,
    required String password,
    required String displayName,
    String? referrer,
  });

  Future<AccountIdentity> signIn({
    required String email,
    required String password,
  });

  Future<void> signInWithProvider(
    AuthProviderKind provider, {
    String? referrer,
  });

  Future<void> requestPasswordReset(String email);

  Future<void> signOut();

  Future<void> requestAccountDeletion();

  Future<bool> isUsernameAvailable(String username);

  Future<HostedCvRecord> claimUsername({
    required String username,
    required String displayName,
    String? professionalTitle,
  });

  Future<HostedCvRecord?> loadOwnerDocument(HostedDocumentKind kind);

  Future<void> registerReferral(String referrer);

  Future<int> loadReferralCount();

  Future<HostedCvRecord> savePdf(
    ValidatedPdfUpload upload, {
    required HostedDocumentKind documentKind,
    required String username,
    required String displayName,
    String? professionalTitle,
  });

  Future<HostedCvRecord> requestManualReview(
    ValidatedPdfUpload upload, {
    required HostedDocumentKind documentKind,
    required String username,
    required String displayName,
    String? professionalTitle,
  });

  Future<HostedCvRecord> setPublished(
    bool isPublished, {
    required HostedDocumentKind documentKind,
  });

  Future<void> deletePdf(HostedDocumentKind documentKind);

  Future<PublicCvRecord> resolvePublicCv(
    String username, {
    required HostedDocumentKind documentKind,
    bool download = false,
  });

  Future<void> submitReport({
    required String username,
    required HostedDocumentKind documentKind,
    required String reason,
    String? details,
  });

  Future<void> recordView({
    required PublicCvRecord cv,
    String? source,
    String? trackingCode,
  });

  Future<CvInsightsData> loadInsights({
    required String publishedCvId,
    required int days,
  });

  Future<TrackingLinkRecord> createTrackingLink({
    required String publishedCvId,
    required String privateLabel,
    String? company,
    String? jobTitle,
  });

  Future<void> updateTrackingLink({
    required String id,
    required String privateLabel,
    String? company,
    String? jobTitle,
    required bool isEnabled,
  });

  Future<void> deleteTrackingLink(String id);
}
