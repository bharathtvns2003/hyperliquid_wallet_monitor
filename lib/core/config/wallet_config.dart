// Edit this list. Bad or duplicate addresses are skipped and shown on the
// watchlist. Only the first kMaxWallets are used.
const List<({String label, String address})> kConfiguredWallets = [
  (label: 'Trader 1', address: '0xf5d81a135f756ca16544e53c20fc20643ec3ad53'),
  (label: 'Trader 2', address: '0xc926ddba8b7617dbc65712f20cf8e1b58b8598d3'),
  (label: 'Trader 3', address: '0xecb63caa47c7c4e77f60f1ce858cf28dc2b82b00'),
  (label: 'Trader 4', address: '0x7b7f72a28fe109fa703eeed7984f2a8a68fedee2'),
  (label: 'Trader 5', address: '0xfc667adba8d4837586078f4fdcdc29804337ca06'),
];

const int kMaxWallets = 5;

// walletdemo://wallets/<address>
const String kDeepLinkScheme = 'walletdemo';
