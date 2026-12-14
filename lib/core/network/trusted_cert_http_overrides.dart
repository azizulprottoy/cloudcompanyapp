import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;

/// Trusts our host's SSL cert chain app-wide. The chain's root
/// ("SSL.com TLS RSA Root CA 2022") is missing from some Android devices'
/// trust stores — and from Dart's own bundled CA list — so plain `dart:io`
/// networking (Dio, `cached_network_image`'s internal client, etc.) fails
/// with CERTIFICATE_VERIFY_FAILED there, even though browsers accept it fine
/// via the OS's own (newer) trust store. Installing this before any network
/// call covers every `HttpClient` the app creates, not just Dio's.
class TrustedCertHttpOverrides extends HttpOverrides {
  TrustedCertHttpOverrides(this._certBytes);

  final List<int> _certBytes;

  static Future<void> install() async {
    final data = await rootBundle.load(
      'assets/certs/sslcom_intermediate.pem',
    );
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    HttpOverrides.global = TrustedCertHttpOverrides(bytes);
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final ctx = context ?? SecurityContext(withTrustedRoots: true);
    ctx.setTrustedCertificatesBytes(_certBytes);
    return super.createHttpClient(ctx);
  }
}
