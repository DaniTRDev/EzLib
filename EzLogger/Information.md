This library seeks to provide an easy way of logging formatted text (with `std::format`) to Console and File.

Architecture:
- `LogSegment` / `LogMessage` — formatted, ANSI-colorizable message representation (non-template `const char *` overloads avoid `std::format_error` for unformatted literals with braces).
- `ILogSink` / `LogSink` — thread-safe sink whose mutex is a strict **leaf lock** (never held while calling `ILogger::pushLog`).
- `ExceptionSink` / `WindowsExceptionSink` — thread-local signal sink (ref-counted global handler registration) and atomic Windows VEH/UEF sink with lock-depth re-entrancy guards to prevent self-deadlock.
- `ILogger` / `Logger` — thread-safe base logger with atomic debug-log control (`enableDebugLogging`, `disableDebugLogging`, `setDebugLogging`, `isDebugLoggingEnabled`), deadlock-free `swap()`, and sink detachment on destruction.
- `SyncLogger` (direct writes) and `AsyncLogger` (condition-variable worker thread, decoupled `m_queueMutex` / `m_threadMutex`, `flush()`, drain-on-shutdown, self-join guard).
- `IOutLogBuffer` / `ConsoleOutLogBuffer` / `FileOutLogBuffer` — independent output destinations.

Lock hierarchy (strict):
`AsyncLogger::m_threadMutex` -> `Logger::m_mutex` -> `AsyncLogger::m_queueMutex` -> `LogSink::m_mutex`

External documentation: [docs/ezlogger.md](../docs/ezlogger.md)
