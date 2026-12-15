import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

Future<void> configureLocalCaTrust() async {
  if (!kDebugMode || defaultTargetPlatform != TargetPlatform.android) return;

  final ByteData certificate;
  try {
    certificate = await rootBundle.load('assets/local-dev/rootCA.crt');
  } on FlutterError {
    throw StateError(
      'The local CA is missing from this debug app. Generate the backend '
      'certificate and rebuild the Flutter app.',
    );
  }

  final securityContext = SecurityContext(withTrustedRoots: true)
    ..setTrustedCertificatesBytes(certificate.buffer.asUint8List());
  HttpOverrides.global = _LocalCaHttpOverrides(securityContext);
}

class _LocalCaHttpOverrides extends HttpOverrides {
  _LocalCaHttpOverrides(this._securityContext);

  final SecurityContext _securityContext;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(_securityContext);
  }
}
