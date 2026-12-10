final RegExp _addressPattern = RegExp(r'^0x[0-9a-fA-F]{40}$');

String? normalizeAddress(String? input) {
  if (input == null) return null;
  final trimmed = input.trim();
  if (!_addressPattern.hasMatch(trimmed)) return null;
  return trimmed.toLowerCase();
}

String shortenAddress(String address) {
  if (address.length <= 12) return address;
  return '${address.substring(0, 6)}…${address.substring(address.length - 4)}';
}
