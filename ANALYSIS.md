# Static and logic checks (what was verified, and how)

Environment: Dart SDK 3.14.3 with a patched `dart:ui`, Flutter framework source (stable branch),
and the source of the packages the app imports (provider, cloud_firestore, firebase_auth,
firebase_storage, firebase_core, image_picker, url_launcher and their platform interfaces).
`meta`, `listen`, `mime` and `web` were replaced with analysis-only stubs because they are
small and do not affect app logic.

## Results
- Parse and format: all Dart files parse and are formatted.
- Full static analysis of lib/ (Flutter widgets included): 1 error, 0 warnings, 44 info.
  - Error: `XFile.path` in sell_screen.dart. This comes from the cross_file checkout used
    here (0.4.0, main branch). image_picker requires cross_file ^0.3.1+1, which has `path`,
    so `flutter pub get` resolves the working version. Not a code defect.
  - Info: 44 "package:flutter/material.dart is deprecated, use package:material_ui" notices
    in this Flutter source. They do not fail `flutter analyze` (unless `--fatal-infos` is set).
- Logic: a script exercised the mock backend (30 checks: roles, review queue, approvals,
  reports, edits and deletes, user status, saved items, offers, notifications, filters). All pass.

## Bugs found and fixed by this analysis
- `Order` clashed with the `Order` class exported by cloud_firestore (fixed with `hide Order`).
- A nullable `createdAt` access (resolved by the fix above).
- `Palette.live` did not exist (use `green`).
- `ColorScheme` named parameters are only accepted by `copyWith` (now built with light/dark + copyWith).
- Two unused imports removed.
- DropdownButtonFormField `value` replaced by `initialValue` (current API).

## Not verified
- Running the app on a device or emulator (layout, navigation, and platform behaviour).
- The widget tests in test/ (they need the Flutter test harness and engine).
- The 44 deprecation notices (a migration to material_ui needs that library's API).
- Firebase rules against a live project.
