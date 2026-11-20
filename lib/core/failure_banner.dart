import 'package:flutter/material.dart';

import 'theme.dart';

/// One place for a failed request or a rejected calculation to be reported, so
/// the wording, the icon and the colour are identical on every screen.
///
/// Unit 3 made the point that a failure state has to keep the user's input and
/// explain what to do next, which is why this is a banner above the form
/// rather than a dialog that has to be dismissed before the fields are
/// visible again.
class FailureBanner extends StatelessWidget {
  const FailureBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBECEC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE6C3C3)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline, color: ClinicTheme.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: ClinicTheme.danger, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// The same shape for a confirmed action, used after INSERT, UPDATE and
/// DELETE so success is as visible as failure.
class SuccessBanner extends StatelessWidget {
  const SuccessBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBEDAD5)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.check_circle_outline,
              color: ClinicTheme.tealDark, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: ClinicTheme.tealDark,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
