// Which Hyperliquid network to talk to. Set at build time:
//   flutter run --dart-define=HL_NETWORK=testnet
// HL_INFO_URL / HL_WS_URL override the endpoints outright (e.g. a proxy).
const String kNetwork = String.fromEnvironment(
  'HL_NETWORK',
  defaultValue: 'mainnet',
);

const bool _testnet = kNetwork == 'testnet';

const String kInfoEndpoint = String.fromEnvironment(
  'HL_INFO_URL',
  defaultValue: _testnet
      ? 'https://api.hyperliquid-testnet.xyz/info'
      : 'https://api.hyperliquid.xyz/info',
);

const String kWsEndpoint = String.fromEnvironment(
  'HL_WS_URL',
  defaultValue: _testnet
      ? 'wss://api.hyperliquid-testnet.xyz/ws'
      : 'wss://api.hyperliquid.xyz/ws',
);
