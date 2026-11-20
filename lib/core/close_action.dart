import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'clinic.dart';

/// The Close button the brief lists among the seven triggers.
///
/// Closing is confirmed first, because a receptionist who is one tap from
/// losing a half-typed booking deserves the question. What happens after the
/// confirmation depends on the platform, and pretending otherwise would be a
/// mistake in the report:
///
///   * Android: SystemNavigator.pop() returns to the launcher, which is the
///     documented way for an app to close itself.
///   * Web: a page cannot close a tab it did not open, so the application
///     signs the user out and returns to the login screen instead. The dialog
///     says so rather than appearing to do nothing.
class CloseAppAction {
  const CloseAppAction._();

  static Future<void> run(BuildContext context, {VoidCallback? onWeb}) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Close the application?'),
          content: Text(
            kIsWeb
                ? 'The browser tab cannot be closed by the application, so '
                    'you will be signed out of ${Clinic.shortName} and '
                    'returned to the sign-in screen.'
                : 'Any booking you have not saved will be lost.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    if (kIsWeb) {
      onWeb?.call();
      return;
    }

    await SystemNavigator.pop();
  }
}
