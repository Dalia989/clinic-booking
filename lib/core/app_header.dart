import 'package:flutter/material.dart';

import 'clinic.dart';

/// Shared header with the clinic name.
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
