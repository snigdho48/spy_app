import 'dart:async';

import 'package:google_fonts/google_fonts.dart';

/// Shared test bootstrap. Disable runtime font downloads so widget/golden
/// tests do not fail when fonts.gstatic.com is unreachable.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  await testMain();
}
