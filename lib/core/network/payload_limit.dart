// REST bodies and socket frames share this cap. Anything larger is dropped
// before JSON parsing.
const int kMaxPayloadBytes = 8 * 1024 * 1024;
