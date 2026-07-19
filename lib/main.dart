import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'src/config/app_config.dart';
import 'src/hosting/cvhere_controller.dart';
import 'src/hosting/hosting_backend.dart';
import 'src/hosting/local_hosting_backend.dart';
import 'src/hosting/supabase_hosting_backend.dart';
import 'src/hosting/unconfigured_hosting_backend.dart';
import 'src/resume_me_app.dart';
import 'src/services/pdf_scanning/local_pdf_scanner.dart';
import 'src/services/pdf_scanning/pdfrx_pdf_document_parser.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  final AppConfig config = AppConfig.fromEnvironment();
  final HostingBackend backend = config.demoMode
      ? LocalHostingBackend()
      : config.hasSupabase
          ? SupabaseHostingBackend(config)
          : const UnconfiguredHostingBackend();
  final CvHereController controller = CvHereController(
    backend: backend,
    pdfScanner: LocalPdfScanner(
      parser: PdfrxPdfDocumentParser(),
    ),
  );
  await controller.initialize();
  runApp(CvHereApp(config: config, controller: controller));
}
