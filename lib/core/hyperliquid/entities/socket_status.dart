enum SocketStatus {
  paused, // not started, or the app is backgrounded / signed out
  connecting,
  open,
  waitingToRetry,
  offline, // platform says no network. we still probe every 30s
}
