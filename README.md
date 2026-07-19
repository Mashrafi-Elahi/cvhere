# CVHere

CVHere is a Flutter/Dart CV builder for Bangladesh students, graduates, and
early-career applicants. It keeps CV Quality separate from job-specific Job
Match and never presents either score as a hiring guarantee.

## Available in this MVP

- form editing for profile, one experience or project, education, skills, and a
  target job description;
- a versioned structured-JSON CV model with an explicit legacy migration path;
- three free templates: Editorial, Essential, and Graduate;
- a debounced live PDF preview powered by the same renderer used for export;
- generated A4 PDF download, print, and operating-system share actions;
- deterministic CV Quality and Job Match score breakdowns;
- local validation for a future `username.cvhere.me` profile URL;
- file selection for future PDF/DOCX/image or LaTeX import workflows.

## Current boundaries

Files selected for import are not yet parsed, uploaded, or compiled. There is
no account system, cloud sync, authoritative username claim, public profile,
OCR, AI service, payment flow, LaTeX compiler, MCP integration, or human
review. Exporting a PDF does not publish it.

## Run locally

Install the stable Flutter SDK, then run from this project directory:

```bash
flutter pub get
dart format .
flutter analyze
flutter test
flutter build web --release
flutter run -d chrome
```

The release web output is written to `build/web`.
