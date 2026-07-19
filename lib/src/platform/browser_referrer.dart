import 'browser_referrer_stub.dart'
    if (dart.library.js_interop) 'browser_referrer_web.dart' as implementation;

String? currentBrowserReferrer() => implementation.currentBrowserReferrer();
