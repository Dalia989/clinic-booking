import 'package:flutter/material.dart';

import 'clinic.dart';

/// The header used by every screen.
///
/// Page 5 of the brief asks for the company name in the frame header, so no
/// screen builds its own AppBar: they all call this, and the clinic name is
/// always the first thing in it. The screen name sits underneath as a
/// subtitle, which keeps the clinic name in the same place on every screen
/// instead of being replaced by it.
class ClinicAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ClinicAppBar({required this.screenTitle, this.actions, super.key});

  final String screenTitle;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(66);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 66,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.local_hospital_outlined, size: 20),
              const SizedBox(width: 8),
              Text(
                Clinic.name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(
              screenTitle,
              style: const TextStyle(fontSize: 12, color: Color(0xFFCFE4E1)),
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}
