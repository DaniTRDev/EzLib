# EzLogger Guide

`EzLogger` is a C++23 logging library that formats messages using `std::format`, supports ANSI color styling, and routes messages through thread-safe sinks to one or more independent output buffers.

- **Umbrella header:** `#include "EzLogger.h"`
- **Internal docs:** [EzLogger/Information.md](../EzLogger/Information.md)

## Architecture

```text
LogSegment / LogMessage
        │
        ▼
ILogSink  (LogSink, ExceptionSink, WindowsExceptionSink)
        │
        ▼
ILogger   (Logger -> SyncLogger | AsyncLogger)
        │
        ▼
IOutLogBuffer  (ConsoleOutLogBuffer, FileOutLogBuffer)
```

## Quick Start

```cpp
#include "EzLogger.h"

int main()
{
    auto logger = EzLogger::createSyncLogger("EzApp", "app.log");
    auto sink = logger->createSink<LogSink>(LogSegment("APP").colorize(Colors::cyan));

    sink->logInfo(LogMessage("Hello, {}!", "EzLogger"));
    sink->logWarn(LogMessage("Low disk space"));
    sink->logError(LogMessage("Failed with code {}", 42));

    logger->enableDebugLogging();
    sink->logDebug(LogMessage("Debug output is now visible"));
    logger->disableDebugLogging();
    return 0;
}
```

`EzLogger::createSyncLogger(std::string_view consoleTitle, std::filesystem::path filePath = "")` opens a `ConsoleOutLogBuffer` (throws `std::runtime_error` on failure) and optionally opens a `FileOutLogBuffer` if `filePath` is non-empty.

## Messages & Color Styling

### `LogSegment` (`include/LogMessage/LogSegment.h`)
Represents a text fragment and a list of `SimpleColor` ANSI modifiers.

- Constructors:
  - `LogSegment()`
  - `explicit LogSegment(const std::string &text)`
  - `explicit LogSegment(const char *text)` (stored literally without format-string parsing)
  - `template <typename... Args> requires(sizeof...(Args) > 0) explicit LogSegment(const char *fmt, Args &&...args)` (uses `std::vformat`)
- Methods: `isInitialized() const`, `colorize(colors...)` (concept-constrained to `SimpleColor`), `getColors()`, `getText()`, `getColorized()`.
- Includes a `std::formatter<SimpleColor>` specialization.

### `LogMessage` (`include/LogMessage/LogMessage.h`)
Composes a prefix and a vector of `LogSegment`s.

- Constructors: `LogMessage()`, `explicit LogMessage(const std::string &msg)`, `explicit LogMessage(const char *msg)` (literal), and `template <typename... Args> requires(sizeof...(Args) > 0) explicit LogMessage(const char *fmt, Args &&...args)`.
- Methods:
  - `isEmpty()` — Returns `true` if default-constructed with no segments.
  - `add(const LogMessage &other)` / `add(const std::string &content)` / `add(const char *content)` / `add(const char *fmt, Args &&...args)`
  - `colorize(Args &&...args)` — Applies `SimpleColor` values to the most recently added segment.
  - `setPrefix(LogSegment prefix)` — Prepends a new prefix segment (moves any existing prefix into the body).
  - `moveTo(LogMessage &other)` — Moves both prefix and segments into `other`.
  - `getColouredMessage()` — Returns ANSI-colorized string (`[prefix] ...`).
  - `getRawMessage()` — Returns plain uncolored string (`[prefix] ...`).

### Available `Colors::*` Constants

- **Styles:** `reset`, `bold`, `dim`, `italic`, `underline`, `blink`, `reverse`, `hidden`, `strike`
- **Foreground:** `black`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan`, `white`
- **Bright foreground:** `brBlack`, `brRed`, `brGreen`, `brYellow`, `brBlue`, `brMagenta`, `brCyan`, `brWhite`
- **Background:** `bgBlack`, `bgRed`, `bgGreen`, `bgYellow`, `bgBlue`, `bgMagenta`, `bgCyan`, `bgWhite`
- **Bright background:** `bgBrBlack`, `bgBrRed`, `bgBrGreen`, `bgBrYellow`, `bgBrBlue`, `bgBrMagenta`, `bgBrCyan`, `bgBrWhite`

## Sinks & Log Levels

Create sinks via `Logger::createSink<LogSinkT>(args...)` (passes `this` as the first constructor argument).

`LogSink` (`include/LogSink.h`) is thread-safe and uses a strict leaf lock (it snapshots the logger pointer and releases `LogSink::m_mutex` before calling `ILogger::pushLog`):
- `logDebug(LogMessage msg)` — Emits only when `logger->isDebugLoggingEnabled()` is `true` (blue `"DEBUG "` prefix).
- `logInfo(LogMessage msg)` — Cyan `"INFO "` prefix.
- `logWarn(LogMessage msg)` — Yellow `"WARNING "` prefix.
- `logError(LogMessage msg)` — Red `"ERROR "` prefix.
- `pushLog(LogMessage msg)` — Pushes message with sink prefix; safely returns `false` if detached.
- `setLogger(ILogger *logger)` — Rebinds the sink to another logger (e.g., after `switchToAsync()`).

Debug logging is controlled atomically on `ILogger` via `enableDebugLogging()`, `disableDebugLogging()`, `setDebugLogging(bool enabled)`, and `isDebugLoggingEnabled()`.

## Sync vs. Async Logging

- **`SyncLogger`** (`include/Loggers/SyncLogger.h`): Writes immediately inside `pushLog()`. Call `switchToAsync()` to transfer sinks, output buffers, and debug-logging state into a new `std::unique_ptr<AsyncLogger>`.
- **`AsyncLogger`** (`include/Loggers/AsyncLogger.h`): Queues messages in `pushLog()` under `m_queueMutex` and wakes a condition-variable-driven worker thread (0% idle CPU). Writes execute **outside** `m_queueMutex` so producers never stall during I/O.
  - Lifecycle methods: `spawnThread()`, `flush()`, `killThread()`, `isInternalThreadAlive()`, `isWorking()`, `setWorking(bool state)`.
  - Shutdown (`killThread()` / `~AsyncLogger()`) drains remaining queued messages and guards against self-join deadlocks.
  - External logging loop: call `AsyncLogger::log(AsyncLogger *logger)` from your own thread.

## Thread-Safety & Lock Hierarchy

To prevent ABBA deadlocks, `EzLogger` enforces one global lock order:

```text
AsyncLogger::m_threadMutex  ->  Logger::m_mutex  ->  AsyncLogger::m_queueMutex  ->  LogSink::m_mutex (leaf)
```

- `Logger::swap()` locks both loggers simultaneously with `std::scoped_lock(m_mutex, destination->m_mutex)` so concurrent `a.swap(&b)` / `b.swap(&a)` calls cannot deadlock.
- `Logger::~Logger()` detaches all sinks before destroying them so sink destructors cannot call back into a torn-down logger.
- `EzLogger::detail::t_lockDepth` tracks same-thread lock depth so signal and Windows exception handlers avoid self-deadlock when interrupting a thread that already holds a logger lock.

## Exception & Signal Sinks

- **`ExceptionSink`** (`include/LogSinks/ExceptionSink.h`):
  - `attachSignalLogger()` / `detachSignalLogger()` — Per-thread signal logging using `thread_local` sink storage and a ref-counted global signal handler installation (restores `SIG_DFL` when the last attached sink detaches).
  - Never throws out of signal handlers and guards against re-entrancy / same-thread lock deadlock.
  - `EZLOGGER_LOG_TRY_CATCH(sink, code)` — Macro wrapping `code` in `try/catch (const std::exception &ex)` and logging to `sink`.
- **`WindowsExceptionSink`** (`include/LogSinks/WindowsExceptionSink.h`, guarded by `EZLIB_WORKING_WINDOWS`):
  - Inherits from `ExceptionSink`.
  - Uses an atomic sink pointer (`std::atomic<LogSink *>`) and explicit attachment flag so `detachWindowsLogger()` cleanly unregisters VEH/UEF handlers even when no previous UEF was installed.
  - Guards against re-entrancy, same-thread lock deadlock, and unmapped exception codes (`"UNKNOWN_EXCEPTION"`).

## Output Buffers

- **`ConsoleOutLogBuffer`** (`include/OutLogBuffers/ConsoleOutLogBuffer.h`): Opens/configures a console buffer on Windows release builds (or `std::cout.rdbuf()` on debug/non-Windows builds) and writes colorized messages.
- **`FileOutLogBuffer`** (`include/OutLogBuffers/FileOutLogBuffer.h`): Opens a file with `std::ios::out | std::ios::trunc` (idempotent if already open) and writes raw (uncolored) messages flushed per line.
- `Logger::pushLog()` treats every buffer independently: if one buffer fails to open, returns `false`, or throws, the remaining buffers still receive the message.
- Custom buffers can be added by implementing `IOutLogBuffer` (`open()`, `close()`, `opened()`, `write(const LogMessage &message)`) and calling `Logger::addBuffer(...)`.

## Tests

- `EzLogger/tests/ConsoleTest.cpp` — Manual interactive test exercising sync logging, colors, async switching, runtime exceptions, signals, and Windows VEH logging.
- `EzLogger/tests/FileTest.cpp` — Automated test verifying sync/async file logging, idempotent `open()`, literal braces, single-space prefixes, and absence of ANSI escape sequences.
- `EzLogger/tests/ConcurrencyTest.cpp` — Automated stress test covering ABBA `swap()`/`pushLog()`, debug-flag preservation across `switchToAsync()`, async burst + `flush()` + prefix preservation, logger destruction safety, independent buffers, `ExceptionSink` signal handling, and `WindowsExceptionSink` attach/detach round-trips.
