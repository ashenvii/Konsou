import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import 'copies_group.dart';
import 'covers_group.dart';
import 'list_files_group.dart';

/// Your data in Settings: lists in and out, the saved copies, the covers.
class DataPart extends StatelessWidget {
  const DataPart({super.key, this.phone = false});

  final bool phone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ListFilesGroup(phone: phone),
      const SizedBox(height: Tokens.space5),
      CopiesGroup(phone: phone),
      const CoversGroup(),
    ],
  );
}
