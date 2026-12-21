This library seeks to provide an easy way of logging formatted text (with `std::format`) to Console and File.

Architecture:
- `LogSegment` / `LogMessage` — formatted, ANSI-colorizable message representation.
- `ILogSink` / `LogSink` — mutex-protected sink with `logDebug`, `logInfo`, `logWarn`, `logError`, and `pushLog`.
- `ExceptionSink` / `WindowsExceptionSink` — signal and Windows VEH/UEF exception logging sinks.
- `ILogger` / `Logger` — mutex-protected base logger managing sinks and output buffers.
- `SyncLogger` (direct writes) and `AsyncLogger` (queued writes via internal or external logging thread).
- `IOutLogBuffer` / `ConsoleOutLogBuffer` / `FileOutLogBuffer` — output destinations.

External documentation: [docs/ezlogger.md](../docs/ezlogger.md)
