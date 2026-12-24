import 'package:flutter/widgets.dart';

/// Non-web platforms do not render the Google Identity Services button.
Widget buildGoogleSignInWebButton() => const SizedBox.shrink();
