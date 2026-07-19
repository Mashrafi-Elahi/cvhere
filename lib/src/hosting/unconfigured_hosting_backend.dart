import 'package:flutter/services.dart';

import 'host_models.dart';
import 'hosting_backend.dart';

class UnconfiguredHostingBackend implements HostingBackend {
  const UnconfiguredHostingBackend();

  HostingException get _error => const HostingException(
        'Online account services are not configured for this build.',
        code: 'supabase_not_configured',
      );

  @override
  bool get isConfigured => false;

  @override
  AccountIdentity? get currentAccount => null;

  @override
  Stream<AccountIdentity?> get authChanges =>
      const Stream<AccountIdentity?>.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<AccountIdentity> signUp({
    required String email,
    required String password,
    required String displayName,
    String? referrer,
  }) =>
      Future<AccountIdentity>.error(_error);

  @override
  Future<AccountIdentity> signIn({
    required String email,
    required String password,
  }) =>
      Future<AccountIdentity>.error(_error);

  @override
  Future<void> signInWithProvider(
    AuthProviderKind provider, {
    String? referrer,
  }) =>
      Future<void>.error(_error);

  @override
  Future<void> requestPasswordReset(String email) => Future<void>.error(_error);

  @override
  Future<void> signOut() async {}

  @override
  Future<void> requestAccountDeletion() => Future<void>.error(_error);

  @override
  Future<bool> isUsernameAvailable(String username) =>
      Future<bool>.error(_error);

  @override
  Future<HostedCvRecord> claimUsername({
    required String username,
    required String displayName,
    String? professionalTitle,
  }) =>
      Future<HostedCvRecord>.error(_error);

  @override
  Future<HostedCvRecord?> loadOwnerDocument(HostedDocumentKind kind) =>
      Future<HostedCvRecord?>.error(_error);

  @override
  Future<void> registerReferral(String referrer) => Future<void>.error(_error);

  @override
  Future<int> loadReferralCount() => Future<int>.error(_error);

  @override
  Future<HostedCvRecord> savePdf(
    ValidatedPdfUpload upload, {
    required HostedDocumentKind documentKind,
    required String username,
    required String displayName,
    String? professionalTitle,
  }) =>
      Future<HostedCvRecord>.error(_error);

  @override
  Future<HostedCvRecord> requestManualReview(
    ValidatedPdfUpload upload, {
    required HostedDocumentKind documentKind,
    required String username,
    required String displayName,
    String? professionalTitle,
  }) =>
      Future<HostedCvRecord>.error(_error);

  @override
  Future<HostedCvRecord> setPublished(
    bool isPublished, {
    required HostedDocumentKind documentKind,
  }) =>
      Future<HostedCvRecord>.error(_error);

  @override
  Future<void> deletePdf(HostedDocumentKind documentKind) =>
      Future<void>.error(_error);

  @override
  Future<PublicCvRecord> resolvePublicCv(
    String username, {
    required HostedDocumentKind documentKind,
    bool download = false,
  }) async {
    if (username.toLowerCase() == 'demo' &&
        documentKind == HostedDocumentKind.cv) {
      final ByteData data =
          await rootBundle.load('assets/demo/cvhere-demo-resume.pdf');
      return PublicCvRecord(
        availability: PublicCvAvailability.available,
        username: 'demo',
        displayName: 'Ayesha Rahman',
        professionalTitle: 'Software Engineer',
        updatedAt: DateTime(2026, 7, 19),
        pdfBytes: data.buffer.asUint8List(),
        publishedCvId: 'demo-cv',
        documentKind: HostedDocumentKind.cv,
      );
    }
    return Future<PublicCvRecord>.error(_error);
  }

  @override
  Future<void> submitReport({
    required String username,
    required HostedDocumentKind documentKind,
    required String reason,
    String? details,
  }) async {
    if (username.toLowerCase() != 'demo') {
      throw _error;
    }
  }

  @override
  Future<void> recordView({
    required PublicCvRecord cv,
    String? source,
    String? trackingCode,
  }) async {}

  @override
  Future<CvInsightsData> loadInsights({
    required String publishedCvId,
    required int days,
  }) =>
      Future<CvInsightsData>.error(_error);

  @override
  Future<TrackingLinkRecord> createTrackingLink({
    required String publishedCvId,
    required String privateLabel,
    String? company,
    String? jobTitle,
  }) =>
      Future<TrackingLinkRecord>.error(_error);

  @override
  Future<void> updateTrackingLink({
    required String id,
    required String privateLabel,
    String? company,
    String? jobTitle,
    required bool isEnabled,
  }) =>
      Future<void>.error(_error);

  @override
  Future<void> deleteTrackingLink(String id) => Future<void>.error(_error);
}
