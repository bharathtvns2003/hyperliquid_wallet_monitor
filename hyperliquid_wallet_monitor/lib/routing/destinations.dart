import '../config/wallet_config.dart';

final RegExp _segment = RegExp(r'^[0-9A-Za-z]{1,64}$');

/// Internal paths a post-sign-in redirect or link may resolve to. Anything
/// else (other hosts, schemes, protocol-relative URLs, unknown paths) is
/// rejected, so links cannot redirect to arbitrary destinations.
String? sanitizeInternalPath(String? raw) {
  if (raw == null || raw.isEmpty || raw.length > 200) return null;
  final Uri uri;
  try {
    uri = Uri.parse(raw);
  } catch (_) {
    return null;
  }
  if (uri.hasScheme || uri.hasAuthority || raw.startsWith('//')) return null;
  final segs = uri.pathSegments;
  if (!uri.path.startsWith('/')) return null;
  if (segs.isEmpty) return '/';
  if (segs.length == 1 && segs[0] == 'alerts') return '/alerts';
  if (segs.length == 1 && segs[0] == 'diagnostics') return '/diagnostics';
  if (segs.length == 1 && segs[0] == 'link-error') return '/link-error';
  if (segs[0] == 'wallets' && segs.length >= 2 && _segment.hasMatch(segs[1])) {
    final base = '/wallets/${segs[1].toLowerCase()}';
    if (segs.length == 2) return base;
    if (segs.length == 3 && segs[2] == 'alert') return '$base/alert';
  }
  return null;
}

/// Maps an external app link to an internal path.
///
/// Accepts `walletdemo://wallets/<address>` (and `walletdemo:///wallets/...`).
/// Malformed links map to `/link-error`; well-formed links to addresses that
/// are not configured still route to the wallet page, which explains that
/// the wallet is unknown. Links never carry or select a profile.
String pathFromAppLink(Uri uri) {
  if (uri.scheme.toLowerCase() != kDeepLinkScheme) return '/link-error';
  final List<String> segs;
  if (uri.host.toLowerCase() == 'wallets') {
    segs = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  } else if (uri.host.isEmpty) {
    final all = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (all.isEmpty || all.first != 'wallets') return '/link-error';
    segs = all.sublist(1);
  } else {
    return '/link-error';
  }
  if (segs.length != 1 || !_segment.hasMatch(segs.single)) {
    return '/link-error';
  }
  return '/wallets/${segs.single.toLowerCase()}';
}
