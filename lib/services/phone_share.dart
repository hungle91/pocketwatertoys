import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// Opens the share sheet of the phone with [png], and ends when the sheet has
/// closed. An iPad points the sheet at [origin].
Future<void> sharePng(Uint8List png, Rect origin) => SharePlus.instance.share(
  ShareParams(
    files: [XFile.fromData(png, mimeType: 'image/png')],
    fileNameOverrides: const ['pocket-water-toys.png'],
    sharePositionOrigin: origin,
  ),
);
