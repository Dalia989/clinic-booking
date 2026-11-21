import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'clinic.dart';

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
