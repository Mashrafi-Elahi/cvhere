import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../platform/browser_referrer.dart';
import '../services/username_policy.dart';
import 'host_models.dart';
import 'hosting_backend.dart';

class SupabaseHostingBackend implements HostingBackend {
  SupabaseHostingBackend(this.config);

  static const String _bucket = 'cv-pdfs';
  static const String _visitorIdKey = 'cvhere.anonymousVisitorId.v1';

  final AppConfig config;
  final StreamController<AccountIdentity?> _authController =
      StreamController<AccountIdentity?>.broadcast();

  StreamSubscription<AuthState>? _authSubscription;
  bool _initialized = false;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  bool get isConfigured => config.hasSupabase;

  @override
  AccountIdentity? get currentAccount =>
      _identityFromUser(_client.auth.currentUser);

  @override
  Stream<AccountIdentity?> get authChanges => _authController.stream;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    if (!config.hasSupabase) {
      throw const HostingException(
        'Online account services are not configured.',
        code: 'supabase_not_configured',
      );
    }
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
    );
    _initialized = true;
    _authSubscription = _client.auth.onAuthStateChange.listen(
      (AuthState state) {
        _authController.add(_identityFromUser(state.session?.user));
      },
    );
  }

  @override
  Future<AccountIdentity> signUp({
    required String email,
    required String password,
    required String displayName,
    String? referrer,
  }) async {
    final String? normalizedReferrer = _normalizedReferrer(referrer);
    try {
      final AuthResponse response = await _client.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        emailRedirectTo: _profileRedirect(normalizedReferrer),
        data: <String, dynamic>{
          'display_name': displayName.trim(),
          if (normalizedReferrer != null) 'referred_by': normalizedReferrer,
        },
      );
      final User? user = response.user;
      if (user == null) {
        throw const HostingException(
          'Signup succeeded, but no account was returned.',
        );
      }
      return _identityFromUser(user)!;
    } on AuthException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<AccountIdentity> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final User? user = response.user;
      if (user == null) {
        throw const HostingException('Login did not return an account.');
      }
      return _identityFromUser(user)!;
    } on AuthException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<void> signInWithProvider(
    AuthProviderKind provider, {
    String? referrer,
  }) async {
    final OAuthProvider oauthProvider = switch (provider) {
      AuthProviderKind.google => OAuthProvider.google,
      AuthProviderKind.linkedin => OAuthProvider.linkedinOidc,
    };
    try {
      final bool started = await _client.auth.signInWithOAuth(
        oauthProvider,
        redirectTo: _profileRedirect(_normalizedReferrer(referrer)),
      );
      if (!started) {
        throw const HostingException('The provider login could not be opened.');
      }
    } on AuthException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<void> registerReferral(String referrer) async {
    _requireUser();
    final String? normalized = _normalizedReferrer(referrer);
    if (normalized == null) return;
    try {
      await _client.rpc<void>(
        'register_referral',
        params: <String, dynamic>{'p_referrer_username': normalized},
      );
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<int> loadReferralCount() async {
    _requireUser();
    try {
      final Object? value = await _client.rpc<Object?>('get_referral_count');
      return switch (value) {
        final int count => count,
        final num count => count.toInt(),
        final String count => int.tryParse(count) ?? 0,
        _ => 0,
      };
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim().toLowerCase(),
        redirectTo: '${config.siteOrigin}/settings',
      );
    } on AuthException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<void> requestAccountDeletion() async {
    _requireUser();
    try {
      await _client.rpc<void>('request_account_deletion');
      await _client.auth.signOut();
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<bool> isUsernameAvailable(String username) async {
    _requireUser();
    try {
      final dynamic result = await _client.rpc<dynamic>(
        'is_username_available',
        params: <String, dynamic>{
          'p_username': username.toLowerCase(),
        },
      );
      return result == true;
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<HostedCvRecord> claimUsername({
    required String username,
    required String displayName,
    String? professionalTitle,
  }) async {
    final User user = _requireUser();
    try {
      await _client.rpc<dynamic>(
        'claim_username',
        params: <String, dynamic>{
          'p_username': username.toLowerCase(),
          'p_display_name': displayName.trim(),
          'p_professional_title': _emptyToNull(professionalTitle),
        },
      );
      return HostedCvRecord(
        ownerId: user.id,
        username: username.toLowerCase(),
        displayName: displayName.trim(),
        professionalTitle: _emptyToNull(professionalTitle),
        originalFilename: '',
        fileSize: 0,
        pageCount: 0,
        scanStatus: 'not_scanned',
        isPublished: false,
        updatedAt: DateTime.now(),
      );
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const HostingException(
          'That public link has already been claimed.',
          code: 'username_taken',
        );
      }
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<HostedCvRecord?> loadOwnerDocument(
    HostedDocumentKind kind,
  ) async {
    final User user = _requireUser();
    final Map<String, dynamic>? profile = await _client
        .from('profiles')
        .select('username,display_name,professional_title,updated_at')
        .eq('user_id', user.id)
        .maybeSingle();
    if (profile == null) return null;
    final Map<String, dynamic>? cv = await _client
        .from('published_cvs')
        .select(
          'id,storage_path,original_filename,file_size,page_count,scan_status,'
          'is_published,updated_at,document_kind,expires_at',
        )
        .eq('user_id', user.id)
        .eq('document_kind', kind.storageValue)
        .maybeSingle();
    if (cv == null && kind == HostedDocumentKind.resume) return null;
    Uri? privatePdfUri;
    if (cv != null) {
      try {
        final String storagePath = cv['storage_path'] as String? ?? '';
        if (storagePath.isEmpty) {
          throw const HostingException(
            'The private PDF path is unavailable.',
            code: 'private_pdf_path_missing',
          );
        }
        final String signedUrl = await _client.storage
            .from(_bucket)
            .createSignedUrl(storagePath, 300);
        privatePdfUri = Uri.tryParse(signedUrl);
      } catch (_) {
        // Metadata remains useful; the UI can show a retryable preview failure.
      }
    }
    return HostedCvRecord(
      ownerId: user.id,
      username: profile['username'] as String? ?? '',
      displayName: profile['display_name'] as String? ?? '',
      professionalTitle: profile['professional_title'] as String?,
      originalFilename: cv?['original_filename'] as String? ?? '',
      fileSize: (cv?['file_size'] as num?)?.toInt() ?? 0,
      pageCount: (cv?['page_count'] as num?)?.toInt() ?? 0,
      scanStatus: cv?['scan_status'] as String? ?? 'not_scanned',
      isPublished: cv?['is_published'] as bool? ?? false,
      updatedAt: _dateTime(
        cv?['updated_at'] ?? profile['updated_at'],
      ),
      documentKind: kind,
      publishedCvId: cv?['id'] as String?,
      privatePdfUri: privatePdfUri,
      expiresAt:
          cv?['expires_at'] == null ? null : _dateTime(cv?['expires_at']),
    );
  }

  @override
  Future<HostedCvRecord> savePdf(
    ValidatedPdfUpload upload, {
    required HostedDocumentKind documentKind,
    required String username,
    required String displayName,
    String? professionalTitle,
  }) async {
    return _uploadPdf(
      upload,
      documentKind: documentKind,
      username: username,
      displayName: displayName,
      professionalTitle: professionalTitle,
      manualReview: false,
    );
  }

  @override
  Future<HostedCvRecord> requestManualReview(
    ValidatedPdfUpload upload, {
    required HostedDocumentKind documentKind,
    required String username,
    required String displayName,
    String? professionalTitle,
  }) async {
    return _uploadPdf(
      upload,
      documentKind: documentKind,
      username: username,
      displayName: displayName,
      professionalTitle: professionalTitle,
      manualReview: true,
    );
  }

  @override
  Future<HostedCvRecord> setPublished(
    bool isPublished, {
    required HostedDocumentKind documentKind,
  }) async {
    _requireUser();
    final HostedCvRecord? existing = await loadOwnerDocument(documentKind);
    if (existing == null || existing.originalFilename.isEmpty) {
      throw const HostingException('Upload a validated PDF first.');
    }
    try {
      await _client.rpc<dynamic>(
        'set_document_publication',
        params: <String, dynamic>{
          'p_published_cv_id': existing.publishedCvId,
          'p_is_published': isPublished,
        },
      );
      return existing.copyWith(
        isPublished: isPublished,
        updatedAt: DateTime.now(),
        expiresAt: isPublished && documentKind.isTemporary
            ? DateTime.now().toUtc().add(
                  documentKind.publicationLifetime!,
                )
            : null,
        clearExpiresAt: !isPublished || !documentKind.isTemporary,
      );
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<void> deletePdf(HostedDocumentKind documentKind) async {
    _requireUser();
    try {
      final FunctionResponse response = await _client.functions.invoke(
        'delete-cv',
        queryParameters: <String, dynamic>{
          'kind': documentKind.storageValue,
        },
      );
      if (response.status < 200 || response.status >= 300) {
        throw const HostingException(
          'The PDF could not be deleted safely.',
          code: 'delete_failed',
        );
      }
    } on FunctionException catch (error) {
      final String code = _functionErrorCode(error) ?? 'delete_failed';
      throw HostingException(
        _deleteErrorMessage(code),
        code: code,
      );
    }
  }

  @override
  Future<PublicCvRecord> resolvePublicCv(
    String username, {
    required HostedDocumentKind documentKind,
    bool download = false,
  }) async {
    final String normalized = username.toLowerCase();
    if (normalized == 'demo' && documentKind == HostedDocumentKind.cv) {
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
    try {
      final FunctionResponse response = await _client.functions.invoke(
        'public-cv',
        method: HttpMethod.get,
        queryParameters: <String, dynamic>{
          'username': normalized,
          'kind': documentKind.storageValue,
          'download': download ? '1' : '0',
        },
      );
      if (response.status == 404) {
        return PublicCvRecord(
          availability: PublicCvAvailability.missing,
          username: normalized,
          documentKind: documentKind,
          message:
              'No published ${documentKind.lowercaseLabel} is available at this link.',
        );
      }
      if (response.status < 200 || response.status >= 300) {
        throw const HostingException('The public CV could not be resolved.');
      }
      final Map<String, dynamic> data =
          Map<String, dynamic>.from(response.data as Map);
      return PublicCvRecord(
        availability: PublicCvAvailability.available,
        username: normalized,
        displayName: data['displayName'] as String?,
        professionalTitle: data['professionalTitle'] as String?,
        updatedAt: _dateTime(data['updatedAt']),
        signedPdfUri: Uri.tryParse(data['pdfUrl'] as String? ?? ''),
        publishedCvId: data['publishedCvId'] as String?,
        documentKind: HostedDocumentKind.fromStorageValue(
          data['documentKind'] ?? documentKind.storageValue,
        ),
        expiresAt:
            data['expiresAt'] == null ? null : _dateTime(data['expiresAt']),
      );
    } on FunctionException catch (error) {
      throw HostingException(error.reasonPhrase ?? 'Public CV lookup failed.');
    }
  }

  @override
  Future<void> submitReport({
    required String username,
    required HostedDocumentKind documentKind,
    required String reason,
    String? details,
  }) async {
    final FunctionResponse response = await _client.functions.invoke(
      'submit-report',
      body: <String, dynamic>{
        'username': username.toLowerCase(),
        'kind': documentKind.storageValue,
        'reason': reason,
        if (_emptyToNull(details) case final String value) 'details': value,
        'anonymousVisitorId': await _anonymousVisitorId(),
      },
    );
    if (response.status < 200 || response.status >= 300) {
      throw const HostingException('The report could not be submitted.');
    }
  }

  @override
  Future<void> recordView({
    required PublicCvRecord cv,
    String? source,
    String? trackingCode,
  }) async {
    if (cv.username == 'demo') return;
    try {
      await _client.functions.invoke(
        'record-view',
        body: <String, dynamic>{
          'username': cv.username,
          'kind': cv.documentKind.storageValue,
          'anonymousVisitorId': await _anonymousVisitorId(),
          if (_emptyToNull(source) case final String value) 'source': value,
          if (_emptyToNull(trackingCode) case final String value)
            'trackingCode': value,
          if (currentBrowserReferrer() case final String value)
            'referrer': value,
        },
      );
    } catch (_) {
      // Analytics must never delay or break the recruiter PDF experience.
    }
  }

  @override
  Future<CvInsightsData> loadInsights({
    required String publishedCvId,
    required int days,
  }) async {
    _requireUser();
    try {
      final dynamic raw = await _client.rpc<dynamic>(
        'get_cv_view_insights',
        params: <String, dynamic>{
          'p_published_cv_id': publishedCvId,
          'p_days': days,
        },
      );
      final Map<String, dynamic> data = Map<String, dynamic>.from(raw as Map);
      final Map<String, int> countries = <String, int>{};
      for (final dynamic item in data['topCountries'] as List? ?? const []) {
        final Map<String, dynamic> row = Map<String, dynamic>.from(item as Map);
        countries[row['country'] as String? ?? 'Unknown'] =
            _asInt(row['views']);
      }
      final Map<String, int> sources = <String, int>{};
      for (final dynamic item in data['topSources'] as List? ?? const []) {
        final Map<String, dynamic> row = Map<String, dynamic>.from(item as Map);
        sources[row['source'] as String? ?? 'direct'] = _asInt(row['views']);
      }
      final List<CvRecentView> recent = <CvRecentView>[];
      for (final dynamic item in data['recentActivity'] as List? ?? const []) {
        final Map<String, dynamic> row = Map<String, dynamic>.from(item as Map);
        recent.add(
          CvRecentView(
            viewedAt: _dateTime(row['viewedAt']),
            country: row['country'] as String? ?? 'Unknown',
            source: row['source'] as String? ?? 'direct',
            deviceCategory: row['deviceCategory'] as String? ?? 'unknown',
            trackingLinkId: row['trackingLinkId'] as String?,
          ),
        );
      }
      final List<TrackingLinkRecord> links = <TrackingLinkRecord>[];
      for (final dynamic item in data['trackingLinks'] as List? ?? const []) {
        final Map<String, dynamic> row = Map<String, dynamic>.from(item as Map);
        links.add(
          TrackingLinkRecord(
            id: row['id'] as String,
            privateLabel: row['privateLabel'] as String,
            company: row['company'] as String?,
            jobTitle: row['jobTitle'] as String?,
            code: row['code'] as String,
            isEnabled: row['isEnabled'] as bool? ?? false,
            createdAt: _dateTime(row['createdAt'] ?? DateTime.now()),
            viewCount: _asInt(row['views']),
            uniqueVisitors: _asInt(row['uniqueVisitors']),
            lastViewedAt: row['lastViewedAt'] == null
                ? null
                : _dateTime(row['lastViewedAt']),
          ),
        );
      }
      return CvInsightsData(
        rangeDays: _asInt(data['rangeDays'], fallback: days),
        totalViews: _asInt(data['totalViews']),
        uniqueVisitors: _asInt(data['uniqueVisitors']),
        viewsToday: _asInt(data['viewsToday']),
        viewsInRange: _asInt(data['viewsInRange']),
        lastViewedAt: data['lastViewedAt'] == null
            ? null
            : _dateTime(data['lastViewedAt']),
        topCountries: countries,
        topSources: sources,
        recentActivity: recent,
        trackingLinks: links,
      );
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<TrackingLinkRecord> createTrackingLink({
    required String publishedCvId,
    required String privateLabel,
    String? company,
    String? jobTitle,
  }) async {
    _requireUser();
    try {
      final dynamic raw = await _client.rpc<dynamic>(
        'create_tracking_link',
        params: <String, dynamic>{
          'p_published_cv_id': publishedCvId,
          'p_private_label': privateLabel.trim(),
          'p_company': _emptyToNull(company),
          'p_job_title': _emptyToNull(jobTitle),
        },
      );
      final Map<String, dynamic> row = Map<String, dynamic>.from(raw as Map);
      return TrackingLinkRecord(
        id: row['id'] as String,
        privateLabel: row['private_label'] as String,
        company: row['company'] as String?,
        jobTitle: row['job_title'] as String?,
        code: row['code'] as String,
        isEnabled: row['is_enabled'] as bool? ?? true,
        createdAt: _dateTime(row['created_at']),
        viewCount: 0,
        uniqueVisitors: 0,
      );
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<void> updateTrackingLink({
    required String id,
    required String privateLabel,
    String? company,
    String? jobTitle,
    required bool isEnabled,
  }) async {
    _requireUser();
    try {
      await _client.from('tracking_links').update(<String, dynamic>{
        'private_label': privateLabel.trim(),
        'company': _emptyToNull(company),
        'job_title': _emptyToNull(jobTitle),
        'is_enabled': isEnabled,
      }).eq('id', id);
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  @override
  Future<void> deleteTrackingLink(String id) async {
    _requireUser();
    try {
      await _client.from('tracking_links').delete().eq('id', id);
    } on PostgrestException catch (error) {
      throw HostingException(error.message, code: error.code);
    }
  }

  User _requireUser() {
    final User? user = _client.auth.currentUser;
    if (user == null) {
      throw const HostingException(
        'Log in to continue.',
        code: 'authentication_required',
      );
    }
    return user;
  }

  Future<String> _anonymousVisitorId() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? existing = preferences.getString(_visitorIdKey);
    if (existing != null && existing.length >= 16) return existing;
    const String alphabet =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_';
    final Random random = Random.secure();
    final String id = List<String>.generate(
      32,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
    await preferences.setString(_visitorIdKey, id);
    return id;
  }

  Future<HostedCvRecord> _uploadPdf(
    ValidatedPdfUpload upload, {
    required HostedDocumentKind documentKind,
    required String username,
    required String displayName,
    required bool manualReview,
    String? professionalTitle,
  }) async {
    final User user = _requireUser();
    final String normalizedUsername = username.trim().toLowerCase();
    final String originalFilename = _safeFilename(upload.originalFilename);
    try {
      final FunctionResponse response = await _client.functions.invoke(
        'upload-cv',
        headers: const <String, String>{
          'Content-Type': 'application/pdf',
        },
        body: upload.bytes,
        queryParameters: <String, dynamic>{
          'username': normalizedUsername,
          'kind': documentKind.storageValue,
          'filename': originalFilename,
          if (manualReview) 'manualReview': '1',
        },
      );
      if (response.status < 200 || response.status >= 300) {
        throw const HostingException(
          'The server could not validate and store this PDF.',
          code: 'server_pdf_validation_failed',
        );
      }
      if (response.data is! Map) {
        throw const HostingException(
          'The upload service returned an invalid response.',
          code: 'invalid_upload_response',
        );
      }
      final Map<String, dynamic> row =
          Map<String, dynamic>.from(response.data as Map);
      return HostedCvRecord(
        ownerId: user.id,
        username: row['username'] as String? ?? normalizedUsername,
        displayName: displayName.trim(),
        professionalTitle: _emptyToNull(professionalTitle),
        originalFilename:
            row['originalFilename'] as String? ?? originalFilename,
        fileSize: _asInt(row['fileSize'], fallback: upload.fileSize),
        pageCount: _asInt(row['pageCount'], fallback: upload.pageCount),
        scanStatus: row['scanStatus'] as String? ??
            (manualReview
                ? 'manual_review_requested'
                : ResumeDecision.uncertain.storageValue),
        isPublished: false,
        updatedAt: _dateTime(row['updatedAt']),
        documentKind: documentKind,
        localBytes: upload.bytes,
        publishedCvId: row['publishedCvId'] as String?,
        expiresAt:
            row['expiresAt'] == null ? null : _dateTime(row['expiresAt']),
      );
    } on FunctionException catch (error) {
      final String code =
          _functionErrorCode(error) ?? 'server_pdf_validation_failed';
      throw HostingException(
        _uploadErrorMessage(code, documentKind),
        code: code,
      );
    }
  }

  static AccountIdentity? _identityFromUser(User? user) {
    if (user == null) return null;
    return AccountIdentity(
      id: user.id,
      email: user.email ?? '',
      emailVerified: user.emailConfirmedAt != null,
      displayName: user.userMetadata?['display_name'] as String?,
    );
  }

  static DateTime _dateTime(Object? value) {
    return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
  }

  static String? _emptyToNull(String? value) {
    final String trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  String _profileRedirect(String? referrer) {
    return Uri.parse('${config.siteOrigin}/profile')
        .replace(
          queryParameters:
              referrer == null ? null : <String, String>{'ref': referrer},
        )
        .toString();
  }

  static String? _normalizedReferrer(String? value) {
    if (value == null || !UsernamePolicy.isValid(value)) return null;
    return UsernamePolicy.normalize(value);
  }

  static String _safeFilename(String value) {
    final String leaf = value
        .split(RegExp(r'[/\\]'))
        .last
        .replaceAll(RegExp(r'[\u0000-\u001f\u007f]'), '')
        .trim();
    return leaf.isEmpty ? 'resume.pdf' : leaf;
  }

  static int _asInt(Object? value, {int fallback = 0}) {
    return value is num ? value.toInt() : fallback;
  }

  static String? _functionErrorCode(FunctionException error) {
    final Object? details = error.details;
    if (details is Map) {
      final Object? value = details['error'];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static String _uploadErrorMessage(
    String code,
    HostedDocumentKind documentKind,
  ) {
    return switch (code) {
      'invalid_content_type' ||
      'invalid_pdf_filename' =>
        'Choose a file with a valid .pdf name and PDF content type.',
      'pdf_too_large' =>
        'The PDF is larger than the ${documentKind.maximumPdfBytes ~/ (1024 * 1024)} MB ${documentKind.label} limit.',
      'pdf_too_many_pages' => 'The PDF has more than the 10-page limit.',
      'encrypted_pdf' =>
        'Password-protected or encrypted PDFs are not supported in version 1.1.',
      'pdf_has_no_pages' ||
      'pdf_first_page_not_renderable' =>
        'The PDF does not contain a usable first page.',
      'malformed_pdf' => 'The file is malformed and could not be parsed.',
      'authentication_required' =>
        'Your session expired. Log in and try the upload again.',
      'pdf_storage_failed' ||
      'pdf_commit_failed' =>
        'The upload could not be completed. Your previous PDF was not replaced.',
      _ => 'The server could not validate and store this PDF.',
    };
  }

  static String _deleteErrorMessage(String code) {
    return switch (code) {
      'authentication_required' =>
        'Your session expired. Log in and try again.',
      'pdf_changed_during_delete' =>
        'The PDF changed during deletion. Refresh before trying again.',
      'pdf_storage_delete_failed' =>
        'The private file could not be removed. Nothing was hidden from retry.',
      _ => 'The PDF could not be deleted safely. Try again.',
    };
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _authController.close();
  }
}
