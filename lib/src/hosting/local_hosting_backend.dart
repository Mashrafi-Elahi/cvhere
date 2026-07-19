import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'host_models.dart';
import 'hosting_backend.dart';

/// Explicit, local-only backend used by tests and `CVHERE_DEMO_MODE`.
///
/// It is never selected merely because Supabase configuration is absent.
class LocalHostingBackend implements HostingBackend {
  LocalHostingBackend({this.persist = true});

  static const String _accountKey = 'cvhere.demo.account.v1';
  static const String _recordKey = 'cvhere.demo.record.v1';
  static const String _pdfKey = 'cvhere.demo.pdf.v1';

  final bool persist;
  final StreamController<AccountIdentity?> _authController =
      StreamController<AccountIdentity?>.broadcast();

  AccountIdentity? _account;
  HostedCvRecord? _record;
  final List<TrackingLinkRecord> _trackingLinks = <TrackingLinkRecord>[];
  bool _initialized = false;

  @override
  bool get isConfigured => true;

  @override
  AccountIdentity? get currentAccount => _account;

  @override
  Stream<AccountIdentity?> get authChanges => _authController.stream;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (!persist) return;

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? accountJson = preferences.getString(_accountKey);
    final String? recordJson = preferences.getString(_recordKey);
    final String? pdf = preferences.getString(_pdfKey);
    if (accountJson != null) {
      _account = AccountIdentity.fromJson(
        jsonDecode(accountJson) as Map<String, dynamic>,
      );
    }
    if (recordJson != null) {
      final HostedCvRecord decoded = HostedCvRecord.fromJson(
        jsonDecode(recordJson) as Map<String, dynamic>,
      );
      _record = decoded.copyWith(
        localBytes: pdf == null ? null : base64Decode(pdf),
      );
    }
  }

  @override
  Future<AccountIdentity> signUp({
    required String email,
    required String password,
    required String displayName,
    String? referrer,
  }) async {
    await _latency();
    if (password.length < 8) {
      throw const HostingException(
        'Use at least 8 characters for your password.',
        code: 'weak_password',
      );
    }
    _account = AccountIdentity(
      id: 'demo-${_randomToken(12)}',
      email: email.trim().toLowerCase(),
      emailVerified: true,
      displayName: displayName.trim(),
    );
    await _save();
    _authController.add(_account);
    return _account!;
  }

  @override
  Future<AccountIdentity> signIn({
    required String email,
    required String password,
  }) async {
    await _latency();
    if (email.trim().isEmpty || password.isEmpty) {
      throw const HostingException('Enter your email and password.');
    }
    _account ??= AccountIdentity(
      id: 'demo-${_randomToken(12)}',
      email: email.trim().toLowerCase(),
      emailVerified: true,
      displayName: 'Demo owner',
    );
    await _save();
    _authController.add(_account);
    return _account!;
  }

  @override
  Future<void> signInWithProvider(
    AuthProviderKind provider, {
    String? referrer,
  }) async {
    await _latency();
    final String label =
        provider == AuthProviderKind.google ? 'Google' : 'LinkedIn';
    _account = AccountIdentity(
      id: 'demo-${_randomToken(12)}',
      email: '${label.toLowerCase()}@example.com',
      emailVerified: true,
      displayName: '$label demo user',
    );
    await _save();
    _authController.add(_account);
  }

  @override
  Future<void> registerReferral(String referrer) async {
    await _latency();
  }

  @override
  Future<int> loadReferralCount() async {
    await _latency();
    return 0;
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    await _latency();
  }

  @override
  Future<void> signOut() async {
    _account = null;
    if (persist) {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      await preferences.remove(_accountKey);
    }
    _authController.add(null);
  }

  @override
  Future<void> requestAccountDeletion() async {
    _account = null;
    _record = null;
    if (persist) {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      await preferences.remove(_accountKey);
      await preferences.remove(_recordKey);
      await preferences.remove(_pdfKey);
    }
    _authController.add(null);
  }

  @override
  Future<bool> isUsernameAvailable(String username) async {
    await _latency(short: true);
    final String normalized = username.toLowerCase();
    if (normalized == 'demo') return false;
    return _record == null || _record!.username == normalized;
  }

  @override
  Future<HostedCvRecord> claimUsername({
    required String username,
    required String displayName,
    String? professionalTitle,
  }) async {
    final AccountIdentity account = _requireAccount();
    await _latency();
    final String normalized = username.toLowerCase();
    if (!await isUsernameAvailable(normalized)) {
      throw const HostingException(
        'That public link has already been claimed.',
        code: 'username_taken',
      );
    }
    _record = HostedCvRecord(
      ownerId: account.id,
      username: normalized,
      displayName: displayName.trim(),
      professionalTitle: professionalTitle?.trim(),
      originalFilename: _record?.originalFilename ?? '',
      fileSize: _record?.fileSize ?? 0,
      pageCount: _record?.pageCount ?? 0,
      scanStatus: _record?.scanStatus ?? 'not_scanned',
      isPublished: _record?.isPublished ?? false,
      updatedAt: DateTime.now(),
      localBytes: _record?.localBytes,
    );
    await _save();
    return _record!;
  }

  @override
  Future<HostedCvRecord?> loadOwnerCv() async {
    _requireAccount();
    await _latency(short: true);
    return _record;
  }

  @override
  Future<HostedCvRecord> savePdf(
    ValidatedPdfUpload upload, {
    required String username,
    required String displayName,
    String? professionalTitle,
  }) async {
    final AccountIdentity account = _requireAccount();
    await _latency();
    _record = HostedCvRecord(
      ownerId: account.id,
      username: username.toLowerCase(),
      displayName: displayName.trim(),
      professionalTitle: professionalTitle?.trim(),
      originalFilename: upload.originalFilename,
      fileSize: upload.fileSize,
      pageCount: upload.pageCount,
      scanStatus: upload.decision.storageValue,
      isPublished: false,
      updatedAt: DateTime.now(),
      localBytes: Uint8List.fromList(upload.bytes),
      publishedCvId: 'demo-${account.id}',
    );
    await _save();
    return _record!;
  }

  @override
  Future<HostedCvRecord> requestManualReview(
    ValidatedPdfUpload upload, {
    required String username,
    required String displayName,
    String? professionalTitle,
  }) async {
    await savePdf(
      upload,
      username: username,
      displayName: displayName,
      professionalTitle: professionalTitle,
    );
    _record = _record!.copyWith(
      scanStatus: 'manual_review_requested',
      isPublished: false,
      updatedAt: DateTime.now(),
    );
    await _save();
    return _record!;
  }

  @override
  Future<HostedCvRecord> setPublished(bool isPublished) async {
    _requireAccount();
    final HostedCvRecord record = _requireRecord();
    if (isPublished && record.localBytes == null) {
      throw const HostingException('Upload a validated PDF first.');
    }
    if (isPublished &&
        record.scanStatus == ResumeDecision.unlikelyResume.storageValue) {
      throw const HostingException(
        'This file needs manual review before it can be published.',
        code: 'manual_review_required',
      );
    }
    await _latency();
    _record = record.copyWith(
      isPublished: isPublished,
      updatedAt: DateTime.now(),
    );
    await _save();
    return _record!;
  }

  @override
  Future<void> deletePdf() async {
    _requireAccount();
    final HostedCvRecord record = _requireRecord();
    _record = record.copyWith(
      originalFilename: '',
      fileSize: 0,
      pageCount: 0,
      scanStatus: 'not_scanned',
      isPublished: false,
      updatedAt: DateTime.now(),
      clearLocalBytes: true,
    );
    await _save();
  }

  @override
  Future<PublicCvRecord> resolvePublicCv(
    String username, {
    bool download = false,
  }) async {
    final String normalized = username.toLowerCase();
    if (normalized == 'demo') {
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
      );
    }
    if (_record == null || _record!.username != normalized) {
      return PublicCvRecord(
        availability: PublicCvAvailability.missing,
        username: normalized,
        message: 'No CVHere profile uses this link.',
      );
    }
    if (!_record!.isPublished) {
      return PublicCvRecord(
        availability: PublicCvAvailability.unpublished,
        username: normalized,
        message: 'This CV is not currently published.',
      );
    }
    return PublicCvRecord(
      availability: PublicCvAvailability.available,
      username: normalized,
      displayName: _record!.displayName,
      professionalTitle: _record!.professionalTitle,
      updatedAt: _record!.updatedAt,
      pdfBytes: _record!.localBytes,
      publishedCvId: 'demo-${_record!.ownerId}',
    );
  }

  @override
  Future<void> submitReport({
    required String username,
    required String reason,
    String? details,
  }) async {
    await _latency();
    if (username.toLowerCase() != 'demo' &&
        (_record == null || _record!.username != username.toLowerCase())) {
      throw const HostingException('That published CV could not be found.');
    }
  }

  @override
  Future<void> recordView({
    required PublicCvRecord cv,
    String? source,
    String? trackingCode,
  }) async {
    // Deliberately non-persistent. Real collection is server-controlled.
  }

  @override
  Future<CvInsightsData> loadInsights({
    required String publishedCvId,
    required int days,
  }) async {
    _requireAccount();
    await _latency(short: true);
    return CvInsightsData(
      rangeDays: days,
      totalViews: 0,
      uniqueVisitors: 0,
      viewsToday: 0,
      viewsInRange: 0,
      topCountries: const <String, int>{},
      topSources: const <String, int>{},
      recentActivity: const <CvRecentView>[],
      trackingLinks: List<TrackingLinkRecord>.unmodifiable(_trackingLinks),
    );
  }

  @override
  Future<TrackingLinkRecord> createTrackingLink({
    required String publishedCvId,
    required String privateLabel,
    String? company,
    String? jobTitle,
  }) async {
    _requireAccount();
    await _latency(short: true);
    final TrackingLinkRecord link = TrackingLinkRecord(
      id: 'demo-link-${_randomToken(8)}',
      privateLabel: privateLabel.trim(),
      company: company?.trim(),
      jobTitle: jobTitle?.trim(),
      code: _randomHex(24),
      isEnabled: true,
      createdAt: DateTime.now(),
      viewCount: 0,
      uniqueVisitors: 0,
    );
    _trackingLinks.insert(0, link);
    return link;
  }

  @override
  Future<void> updateTrackingLink({
    required String id,
    required String privateLabel,
    String? company,
    String? jobTitle,
    required bool isEnabled,
  }) async {
    _requireAccount();
    final int index =
        _trackingLinks.indexWhere((TrackingLinkRecord link) => link.id == id);
    if (index < 0) throw const HostingException('Tracking link not found.');
    _trackingLinks[index] = _trackingLinks[index].copyWith(
      privateLabel: privateLabel.trim(),
      company: company?.trim(),
      jobTitle: jobTitle?.trim(),
      isEnabled: isEnabled,
    );
  }

  @override
  Future<void> deleteTrackingLink(String id) async {
    _requireAccount();
    _trackingLinks.removeWhere((TrackingLinkRecord link) => link.id == id);
  }

  AccountIdentity _requireAccount() {
    final AccountIdentity? account = _account;
    if (account == null) {
      throw const HostingException(
        'Log in to continue.',
        code: 'authentication_required',
      );
    }
    return account;
  }

  HostedCvRecord _requireRecord() {
    final HostedCvRecord? record = _record;
    if (record == null) {
      throw const HostingException(
        'Claim your public link first.',
        code: 'profile_required',
      );
    }
    return record;
  }

  Future<void> _save() async {
    if (!persist) return;
    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      if (_account != null) {
        await preferences.setString(
          _accountKey,
          jsonEncode(_account!.toJson()),
        );
      }
      if (_record != null) {
        await preferences.setString(
          _recordKey,
          jsonEncode(_record!.toJson()),
        );
        if (_record!.localBytes case final Uint8List bytes) {
          await preferences.setString(_pdfKey, base64Encode(bytes));
        } else {
          await preferences.remove(_pdfKey);
        }
      }
    } catch (_) {
      // Browser preference quotas vary. Explicit demo mode remains usable in
      // memory even when a large fake PDF cannot survive a refresh.
    }
  }

  Future<void> _latency({bool short = false}) {
    return Future<void>.delayed(
      Duration(milliseconds: short ? 90 : 220),
    );
  }

  static String _randomToken(int length) {
    const String alphabet = 'abcdefghjkmnpqrstuvwxyz23456789';
    final Random random = Random.secure();
    return List<String>.generate(
      length,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }

  static String _randomHex(int length) {
    const String alphabet = '0123456789abcdef';
    final Random random = Random.secure();
    return List<String>.generate(
      length,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }
}
