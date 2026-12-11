import 'package:flutter/material.dart';

import '../theme/app_text.dart';

/// Small section title with an optional trailing caption.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.title, {super.key, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.title(17))),
          if (trailing != null) Text(trailing!, style: AppText.label(12.5)),
        ],
      ),
    );
  }
}
