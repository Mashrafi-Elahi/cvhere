import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/pdf_scanning/local_pdf_scanner.dart';
import '../services/pdf_scanning/pdf_scan_models.dart';
import 'host_models.dart';
import 'hosting_backend.dart';

class CvHereController extends ChangeNotifier {
  CvHereController({
    required this.backend,
    required this.pdfScanner,
  });

  final HostingBackend backend;
  final LocalPdfScanner pdfScanner;

  StreamSubscription<AccountIdentity?>? _authSubscription;
  AccountIdentity? _account;
  final Map<HostedDocumentKind, HostedCvRecord> _ownerDocuments =
      <HostedDocumentKind, HostedCvRecord>{};
  HostedDocumentKind _selectedDocumentKind = HostedDocumentKind.cv;
  PdfUploadCandidate? _candidate;
  PdfScanResult? _scanResult;
  PdfScanProgress? _scanProgress;
  PdfScanCancellationToken? _scanCancellation;
  CvInsightsData? _insights;
  Object? _insightsError;
  Object? _error;
  String? _notice;
  bool _initializing = true;
  bool _busy = false;
  bool _scanning = false;
  bool _insightsLoading = false;
  bool _disposed = false;
  int _operationGeneration = 0;
  int _insightsGeneration = 0;
  int _authGeneration = 0;
  int _ownerStateGeneration = 0;

  AccountIdentity? get account => _account;
  HostedCvRecord? get ownerCv => _ownerDocuments[HostedDocumentKind.cv];
  HostedCvRecord? get ownerResume => _ownerDocuments[HostedDocumentKind.resume];
  HostedCvRecord? ownerDocument(HostedDocumentKind kind) =>
      _ownerDocuments[kind];
  HostedCvRecord? get ownerProfile => ownerCv ?? ownerResume;
  HostedDocumentKind get selectedDocumentKind => _selectedDocumentKind;
  PdfUploadCandidate? get uploadCandidate => _candidate;
  PdfScanResult? get scanResult => _scanResult;
  PdfScanProgress? get scanProgress => _scanProgress;
  Object? get error => _error;
  String? get notice => _notice;
  bool get initializing => _initializing;
  bool get busy => _busy;
  bool get scanning => _scanning;
  CvInsightsData? get insights => _insights;
  Object? get insightsError => _insightsError;
  bool get insightsLoading => _insightsLoading;
  bool get onlineServicesAvailable => backend.isConfigured;
  bool get isAuthenticated => _account != null;

  bool get hasUploadReady =>
      _candidate != null &&
      _scanResult != null &&
      !_scanResult!.requiresManualReview;

  Future<void> initialize() async {
    try {
      await backend.initialize();
      _account = backend.currentAccount;
      _authSubscription = backend.authChanges.listen(_onAuthChanged);
      if (_account != null) {
        final int ownerGeneration = ++_ownerStateGeneration;
        final Map<HostedDocumentKind, HostedCvRecord> ownerDocuments =
            await _loadOwnerDocuments();
        if (ownerGeneration == _ownerStateGeneration) {
          _replaceOwnerDocuments(ownerDocuments);
        }
      }
    } catch (error) {
      _error = error;
    } finally {
      _initializing = false;
      _notify();
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
    String? referrer,
  }) async {
    return _guard(() async {
      final AccountIdentity account = await backend.signUp(
        email: email,
        password: password,
        displayName: displayName,
        referrer: referrer,
      );
      final int generation = ++_authGeneration;
      _account = account;
      _notice = account.emailVerified
          ? 'Account created. Claim your public link next.'
          : 'Check your inbox to verify your email, then log in.';
      if (account.emailVerified) {
        await _registerReferralQuietly(referrer);
        final int ownerGeneration = ++_ownerStateGeneration;
        final Map<HostedDocumentKind, HostedCvRecord> ownerDocuments =
            await _loadOwnerDocuments();
        if (generation == _authGeneration &&
            ownerGeneration == _ownerStateGeneration &&
            _account?.id == account.id &&
            !_disposed) {
          _replaceOwnerDocuments(ownerDocuments);
        }
      }
    });
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    return _guard(() async {
      final AccountIdentity account =
          await backend.signIn(email: email, password: password);
      final int generation = ++_authGeneration;
      final int ownerGeneration = ++_ownerStateGeneration;
      _account = account;
      final Map<HostedDocumentKind, HostedCvRecord> ownerDocuments =
          await _loadOwnerDocuments();
      if (generation == _authGeneration &&
          ownerGeneration == _ownerStateGeneration &&
          _account?.id == account.id &&
          !_disposed) {
        _replaceOwnerDocuments(ownerDocuments);
      }
      _notice = 'Welcome back.';
    });
  }

  Future<bool> signInWithProvider(
    AuthProviderKind provider, {
    String? referrer,
  }) async {
    return _guard(() async {
      await backend.signInWithProvider(provider, referrer: referrer);
      _notice = 'Finish signing in with your provider.';
    });
  }

  Future<void> registerReferral(String? referrer) async {
    await _registerReferralQuietly(referrer);
    _notify();
  }

  Future<bool> requestPasswordReset(String email) {
    return _guard(() async {
      await backend.requestPasswordReset(email);
      _notice = 'Password reset instructions were sent if the account exists.';
    });
  }

  Future<bool> signOut() async {
    return _guard(() async {
      cancelScan();
      _authGeneration++;
      _ownerStateGeneration++;
      _insightsGeneration++;
      await backend.signOut();
      _account = null;
      _ownerDocuments.clear();
      _insights = null;
      _candidate = null;
      _scanResult = null;
      _notice = 'You are logged out.';
    });
  }

  Future<bool> requestAccountDeletion() async {
    return _guard(() async {
      cancelScan();
      _authGeneration++;
      _ownerStateGeneration++;
      _insightsGeneration++;
      await backend.requestAccountDeletion();
      _account = null;
      _ownerDocuments.clear();
      _insights = null;
      _candidate = null;
      _scanResult = null;
      _notice = 'Your account deletion request was accepted.';
    });
  }

  Future<bool> isUsernameAvailable(String username) {
    return backend.isUsernameAvailable(username);
  }

  Future<bool> claimUsername({
    required String username,
    required String displayName,
    String? professionalTitle,
  }) async {
    return _guard(() async {
      final int generation = ++_ownerStateGeneration;
      final HostedCvRecord ownerCv = await backend.claimUsername(
        username: username,
        displayName: displayName,
        professionalTitle: professionalTitle,
      );
      if (generation == _ownerStateGeneration) {
        _ownerDocuments[HostedDocumentKind.cv] = ownerCv;
      }
      _notice = 'Your CVHere link is reserved.';
    });
  }

  void selectDocumentKind(
    HostedDocumentKind kind, {
    bool notify = true,
  }) {
    if (_selectedDocumentKind == kind) return;
    cancelScan(notify: false);
    _selectedDocumentKind = kind;
    _insights = null;
    _insightsError = null;
    _insightsGeneration++;
    _notice = null;
    _error = null;
    if (notify) _notify();
  }

  Future<bool> scanPdf(
    PdfUploadCandidate candidate, {
    HostedDocumentKind? documentKind,
  }) async {
    final HostedDocumentKind kind = documentKind ?? _selectedDocumentKind;
    _selectedDocumentKind = kind;
    final int generation = ++_operationGeneration;
    _scanCancellation?.cancel();
    final PdfScanCancellationToken token = PdfScanCancellationToken();
    _scanCancellation = token;
    _candidate = candidate;
    _scanResult = null;
    _scanProgress = const PdfScanProgress(PdfScanStage.readingFile);
    _error = null;
    _notice = null;
    _scanning = true;
    _notify();

    try {
      final PdfScanResult result = await pdfScanner.scan(
        candidate,
        maximumBytes: kind.maximumPdfBytes,
        cancellationToken: token,
        onProgress: (PdfScanProgress progress) {
          if (generation != _operationGeneration || _disposed) return;
          _scanProgress = progress;
          _notify();
        },
      );
      if (generation != _operationGeneration || token.isCancelled) return false;
      _scanResult = result;
      _notice = switch (result.resumeDecision) {
        ResumeLikenessDecision.likelyResume =>
          'Validation complete. This looks like a résumé.',
        ResumeLikenessDecision.uncertain =>
          'Validation complete. Confirm this is your résumé before uploading.',
        ResumeLikenessDecision.unlikelyResume =>
          'This file does not look like a résumé and needs manual review.',
      };
      return true;
    } on PdfScanCancelledException {
      if (generation == _operationGeneration) {
        _notice = 'Scan cancelled. Nothing was uploaded.';
      }
      return false;
    } on PdfValidationException catch (error) {
      if (generation == _operationGeneration) {
        _error = error;
      }
      return false;
    } catch (error) {
      if (generation == _operationGeneration) {
        _error = HostingException(
          'This PDF could not be scanned: $error',
          code: 'scan_failed',
        );
      }
      return false;
    } finally {
      if (generation == _operationGeneration) {
        _scanning = false;
        _scanCancellation = null;
        _notify();
      }
    }
  }

  void cancelScan({bool notify = true}) {
    _operationGeneration++;
    _scanCancellation?.cancel();
    _scanCancellation = null;
    _scanning = false;
    _scanProgress = null;
    _candidate = null;
    _scanResult = null;
    if (notify) {
      _notice = 'Scan cancelled. Nothing was uploaded.';
      _notify();
    }
  }

  Future<bool> uploadValidatedPdf({
    required String username,
    required String displayName,
    String? professionalTitle,
    bool ownerConfirmedUncertain = false,
    HostedDocumentKind? documentKind,
  }) async {
    final HostedDocumentKind kind = documentKind ?? _selectedDocumentKind;
    final PdfUploadCandidate? candidate = _candidate;
    final PdfScanResult? result = _scanResult;
    if (candidate == null || result == null) {
      _error = const HostingException('Select and validate a PDF first.');
      _notify();
      return false;
    }
    if (result.requiresManualReview) {
      _error = const HostingException(
        'Automatic publishing is blocked. Rescan another PDF or request review.',
        code: 'manual_review_required',
      );
      _notify();
      return false;
    }
    if (result.requiresOwnerConfirmation && !ownerConfirmedUncertain) {
      _error = const HostingException(
        'Confirm that this file is your résumé before uploading.',
        code: 'owner_confirmation_required',
      );
      _notify();
      return false;
    }
    return _guard(() async {
      final int generation = ++_ownerStateGeneration;
      final HostedCvRecord ownerCv = await backend.savePdf(
        ValidatedPdfUpload(
          bytes: candidate.bytes,
          originalFilename: candidate.fileName,
          pageCount: result.pageCount,
          decision: switch (result.resumeDecision) {
            ResumeLikenessDecision.likelyResume => ResumeDecision.likelyResume,
            ResumeLikenessDecision.uncertain => ResumeDecision.uncertain,
            ResumeLikenessDecision.unlikelyResume =>
              ResumeDecision.unlikelyResume,
          },
          reasons: result.reasons,
        ),
        documentKind: kind,
        username: username,
        displayName: displayName,
        professionalTitle: professionalTitle,
      );
      if (generation == _ownerStateGeneration) {
        _ownerDocuments[kind] = ownerCv;
      }
      _notice =
          '${kind.label} uploaded privately. Review it before publishing.';
    });
  }

  Future<bool> requestManualReview({
    required String username,
    required String displayName,
    String? professionalTitle,
    HostedDocumentKind? documentKind,
  }) async {
    final HostedDocumentKind kind = documentKind ?? _selectedDocumentKind;
    final PdfUploadCandidate? candidate = _candidate;
    final PdfScanResult? result = _scanResult;
    if (candidate == null || result == null || !result.requiresManualReview) {
      _error = const HostingException(
        'A completed unlikely-résumé scan is required for manual review.',
      );
      _notify();
      return false;
    }
    return _guard(() async {
      final int generation = ++_ownerStateGeneration;
      final HostedCvRecord ownerCv = await backend.requestManualReview(
        ValidatedPdfUpload(
          bytes: candidate.bytes,
          originalFilename: candidate.fileName,
          pageCount: result.pageCount,
          decision: ResumeDecision.unlikelyResume,
          reasons: result.reasons,
        ),
        documentKind: kind,
        username: username,
        displayName: displayName,
        professionalTitle: professionalTitle,
      );
      if (generation == _ownerStateGeneration) {
        _ownerDocuments[kind] = ownerCv;
      }
      _notice =
          'Manual review requested. The PDF remains private while it is reviewed.';
    });
  }

  Future<bool> setPublished(
    bool value, {
    HostedDocumentKind? documentKind,
  }) async {
    final HostedDocumentKind kind = documentKind ?? _selectedDocumentKind;
    return _guard(() async {
      final int generation = ++_ownerStateGeneration;
      final HostedCvRecord ownerCv = await backend.setPublished(
        value,
        documentKind: kind,
      );
      if (generation == _ownerStateGeneration) {
        _ownerDocuments[kind] = ownerCv;
      }
      _notice = value
          ? kind.isTemporary
              ? 'Your résumé is live for 30 days.'
              : 'Your CV is live.'
          : 'Your ${kind.lowercaseLabel} is unpublished. '
              'New public requests are blocked.';
    });
  }

  Future<bool> deletePdf({HostedDocumentKind? documentKind}) async {
    final HostedDocumentKind kind = documentKind ?? _selectedDocumentKind;
    return _guard(() async {
      final int generation = ++_ownerStateGeneration;
      await backend.deletePdf(kind);
      if (generation == _ownerStateGeneration) {
        _ownerDocuments[kind] = _ownerDocuments[kind]?.copyWith(
              originalFilename: '',
              fileSize: 0,
              pageCount: 0,
              scanStatus: 'not_scanned',
              isPublished: false,
              updatedAt: DateTime.now(),
              clearLocalBytes: true,
              clearExpiresAt: true,
            ) ??
            _profilePlaceholder(kind);
      }
      _candidate = null;
      _scanResult = null;
      _notice = 'The hosted ${kind.label} PDF was deleted.';
    });
  }

  Future<PublicCvRecord> resolvePublicCv(
    String username, {
    HostedDocumentKind documentKind = HostedDocumentKind.cv,
    bool download = false,
  }) {
    return backend.resolvePublicCv(
      username,
      documentKind: documentKind,
      download: download,
    );
  }

  Future<bool> submitReport({
    required String username,
    HostedDocumentKind documentKind = HostedDocumentKind.cv,
    required String reason,
    String? details,
  }) async {
    return _guard(() async {
      await backend.submitReport(
        username: username,
        documentKind: documentKind,
        reason: reason,
        details: details,
      );
      _notice = 'Thanks. Your report was submitted for review.';
    });
  }

  Future<void> recordView({
    required PublicCvRecord cv,
    String? source,
    String? trackingCode,
  }) {
    return backend.recordView(
      cv: cv,
      source: source,
      trackingCode: trackingCode,
    );
  }

  Future<void> loadInsights({int days = 7}) async {
    final int generation = ++_insightsGeneration;
    final String? publishedCvId =
        ownerDocument(_selectedDocumentKind)?.publishedCvId;
    if (publishedCvId == null) {
      _insights = CvInsightsData.empty(rangeDays: days);
      _insightsError = null;
      _notify();
      return;
    }
    _insightsLoading = true;
    _insightsError = null;
    _notify();
    try {
      final CvInsightsData insights = await backend.loadInsights(
        publishedCvId: publishedCvId,
        days: days,
      );
      if (_disposed ||
          generation != _insightsGeneration ||
          ownerDocument(_selectedDocumentKind)?.publishedCvId !=
              publishedCvId) {
        return;
      }
      _insights = insights;
    } catch (error) {
      if (_disposed || generation != _insightsGeneration) return;
      _insightsError = error;
    } finally {
      if (!_disposed && generation == _insightsGeneration) {
        _insightsLoading = false;
        _notify();
      }
    }
  }

  Future<bool> createTrackingLink({
    required String privateLabel,
    String? company,
    String? jobTitle,
  }) async {
    final String? publishedCvId =
        ownerDocument(_selectedDocumentKind)?.publishedCvId;
    if (publishedCvId == null) {
      _error = const HostingException(
        'Upload a PDF before creating tracked application links.',
      );
      _notify();
      return false;
    }
    final bool succeeded = await _guard(() async {
      await backend.createTrackingLink(
        publishedCvId: publishedCvId,
        privateLabel: privateLabel,
        company: company,
        jobTitle: jobTitle,
      );
      _notice = 'Tracked application link created.';
    });
    if (succeeded) await loadInsights(days: _insights?.rangeDays ?? 7);
    return succeeded;
  }

  Future<bool> updateTrackingLink({
    required TrackingLinkRecord link,
    required String privateLabel,
    String? company,
    String? jobTitle,
    required bool isEnabled,
  }) async {
    final bool succeeded = await _guard(() async {
      await backend.updateTrackingLink(
        id: link.id,
        privateLabel: privateLabel,
        company: company,
        jobTitle: jobTitle,
        isEnabled: isEnabled,
      );
      _notice =
          isEnabled ? 'Tracking link updated.' : 'Tracking link disabled.';
    });
    if (succeeded) await loadInsights(days: _insights?.rangeDays ?? 7);
    return succeeded;
  }

  Future<bool> deleteTrackingLink(String id) async {
    final bool succeeded = await _guard(() async {
      await backend.deleteTrackingLink(id);
      _notice = 'Tracking link deleted. Your published '
          '${_selectedDocumentKind.lowercaseLabel} is unchanged.';
    });
    if (succeeded) await loadInsights(days: _insights?.rangeDays ?? 7);
    return succeeded;
  }

  void clearMessage() {
    _error = null;
    _notice = null;
    _notify();
  }

  Future<bool> _guard(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    _notice = null;
    _notify();
    try {
      await action();
      return true;
    } catch (error) {
      _error = error;
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> _onAuthChanged(AccountIdentity? account) async {
    if (_disposed) return;
    final int generation = ++_authGeneration;
    final int ownerGeneration = ++_ownerStateGeneration;
    _insightsGeneration++;
    _account = account;
    if (account == null) {
      _ownerDocuments.clear();
      _insights = null;
    } else {
      try {
        final Map<HostedDocumentKind, HostedCvRecord> ownerDocuments =
            await _loadOwnerDocuments();
        if (_disposed ||
            generation != _authGeneration ||
            ownerGeneration != _ownerStateGeneration ||
            _account?.id != account.id) {
          return;
        }
        _replaceOwnerDocuments(ownerDocuments);
      } catch (error) {
        if (_disposed ||
            generation != _authGeneration ||
            ownerGeneration != _ownerStateGeneration) {
          return;
        }
        _error = error;
      }
    }
    if (generation == _authGeneration) _notify();
  }

  Future<void> _registerReferralQuietly(String? referrer) async {
    final String normalized = referrer?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty || _account == null) return;
    try {
      await backend.registerReferral(normalized);
    } catch (_) {
      // Referral credit must never block authentication or the owner dashboard.
    }
  }

  Future<Map<HostedDocumentKind, HostedCvRecord>> _loadOwnerDocuments() async {
    final Map<HostedDocumentKind, HostedCvRecord> documents =
        <HostedDocumentKind, HostedCvRecord>{};
    for (final HostedDocumentKind kind in HostedDocumentKind.values) {
      final HostedCvRecord? document = await backend.loadOwnerDocument(kind);
      if (document != null) documents[kind] = document;
    }
    return documents;
  }

  void _replaceOwnerDocuments(
    Map<HostedDocumentKind, HostedCvRecord> documents,
  ) {
    _ownerDocuments
      ..clear()
      ..addAll(documents);
  }

  HostedCvRecord _profilePlaceholder(HostedDocumentKind kind) {
    final HostedCvRecord? profile = ownerProfile;
    final AccountIdentity? account = _account;
    return HostedCvRecord(
      ownerId: profile?.ownerId ?? account?.id ?? '',
      username: profile?.username ?? '',
      displayName: profile?.displayName ?? account?.displayName ?? '',
      professionalTitle: profile?.professionalTitle,
      originalFilename: '',
      fileSize: 0,
      pageCount: 0,
      scanStatus: 'not_scanned',
      isPublished: false,
      updatedAt: DateTime.now(),
      documentKind: kind,
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _operationGeneration++;
    _insightsGeneration++;
    _authGeneration++;
    _ownerStateGeneration++;
    _scanCancellation?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}
