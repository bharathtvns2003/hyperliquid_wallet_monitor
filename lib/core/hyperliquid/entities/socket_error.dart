enum SocketError {
  noNetwork,
  couldNotOpen,
  connectionFailed,
  connectionError,
  closedByServer,
  serverError, // serverMessage has the server's own text, when it sent one
  heartbeatTimedOut,
}
