# EzLogger Guide

`EzLogger` is a C++23 logging library that formats messages using `std::format`, supports ANSI color styling, and routes messages through sinks to one or more output buffers.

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
    return 0;
}
```

`EzLogger::createSyncLogger(std::string_view consoleTittle, std::filesystem::path filePath = "")` opens a `ConsoleOutLogBuffer` (throws `std::runtime_error` on failure) and optionally opens a `FileOutLogBuffer` if `filePath` is non-empty.

## Messages & Color Styling

### `LogSegment` (`include/LogMessage/LogSegment.h`)
Represents a formatted text fragment and a list of `SimpleColor` ANSI modifiers.

- Constructors: `LogSegment()`, `explicit LogSegment(const std::string &text)`, `template <typename... Args> explicit LogSegment(const char *fmt, Args &&...args)` (uses `std::vformat`).
- Methods: `isInitialized()`, `colorize(colors...)` (concept-constrained to `SimpleColor`), `getColors()`, `getText()`, `getColorized()`.
- Includes a `std::formatter<SimpleColor>` specialization.

### `LogMessage` (`include/LogMessage/LogMessage.h`)
Composes a prefix and a vector of `LogSegment`s.

- Constructors: `LogMessage()`, `explicit LogMessage(const std::string &msg)`, `template <typename... Args> explicit LogMessage(const char *fmt, Args &&...args)`.
- Methods:
  - `isEmpty()` — Returns `true` if default-constructed with no segments.
  - `add(LogMessage &other)` / `add(const std::string &content)` / `add(const char *fmt, Args &&...args)`
  - `colorize(Args &&...args)` — Applies `SimpleColor` values to the most recently added segment.
  - `setPrefix(LogSegment prefix)` — Prepends a new prefix segment (moves any existing prefix into the body).
  - `moveTo(LogMessage &other)` — Moves segments into `other`.
  - `getColouredMessage()` — Returns ANSI-colorized string.
  - `getRawMessage()` — Returns plain uncolored string.

### Available `Colors::*` Constants

- **Styles:** `reset`, `bold`, `dim`, `italic`, `underline`, `blink`, `reverse`, `hidden`, `strike`
- **Foreground:** `black`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan`, `white`
- **Bright foreground:** `brBlack`, `brRed`, `brGreen`, `brYellow`, `brBlue`, `brMagenta`, `brCyan`, `brWhite`
- **Background:** `bgBlack`, `bgRed`, `bgGreen`, `bgYellow`, `bgBlue`, `bgMagenta`, `bgCyan`, `bgWhite`
- **Bright background:** `bgBrBlack`, `bgBrRed`, `bgBrGreen`, `bgBrYellow`, `bgBrBlue`, `bgBrMagenta`, `bgBrCyan`, `bgBrWhite`

## Sinks & Log Levels

Create sinks via `Logger::createSink<LogSinkT>(args...)` (passes `this` as the first constructor argument).

`LogSink` (`include/LogSink.h`) is mutex-protected and implements `ILogSink`:
- `logDebug(LogMessage msg)` — Emits only when `m_logger->isDebugLoggingEnabled()` is `true` (blue `"DEBUG "` prefix).
- `logInfo(LogMessage msg)` — Cyan `"INFO "` prefix.
- `logWarn(LogMessage msg)` — Yellow `"WARNING "` prefix.
- `logError(LogMessage msg)` — Red `"ERROR "` prefix.
- `pushLog(LogMessage msg)` — Pushes message with sink prefix.
- `setLogger(ILogger *logger)` — Rebinds the sink to another logger (useful after `switchToAsync()`).

## Sync vs. Async Logging

- **`SyncLogger`** (`include/Loggers/SyncLogger.h`): Writes immediately inside `pushLog()`. Call `switchToAsync()` to transfer sinks and out buffers into a new `std::unique_ptr<AsyncLogger>`.
- **`AsyncLogger`** (`include/Loggers/AsyncLogger.h`): Queues messages in `pushLog()`. Either spawn an internal worker thread via `spawnThread()` or drain the queue manually from your own thread via `AsyncLogger::log(AsyncLogger *logger)`.
  - Lifecycle methods: `isInternalThreadAlive()`, `isWorking()`, `setWorking(bool state)`, `killThread()`.

## Exception & Signal Sinks

- **`ExceptionSink`** (`include/LogSinks/ExceptionSink.h`):
  - `attachSignalLogger()` / `detachSignalLogger()` — Per-thread signal logging (detach on the same thread that attached it).
  - `EZLOGGER_LOG_TRY_CATCH(sink, code)` — Macro wrapping `code` in a `try/catch (std::exception &ex)` and logging to `sink`.
- **`WindowsExceptionSink`** (`include/LogSinks/WindowsExceptionSink.h`, guarded by `EZLIB_WORKING_WINDOWS`):
  - Inherits from `ExceptionSink`.
  - `attachWindowsLogger()` / `detachWindowsLogger()` — Installs/removes process-level VEH and UEF handlers.

## Output Buffers

- **`ConsoleOutLogBuffer`** (`include/OutLogBuffers/ConsoleOutLogBuffer.h`): Opens/configures a console buffer and writes colorized messages.
- **`FileOutLogBuffer`** (`include/OutLogBuffers/FileOutLogBuffer.h`): Opens a file with `std::ios::out | std::ios::trunc` and writes raw (uncolored) messages flushed per line.
- Custom buffers can be added by implementing `IOutLogBuffer` (`open()`, `close()`, `opened()`, `write(const LogMessage &message)`) and calling `Logger::addBuffer(...)`.

## Testing Notes

`EzLogger/tests/ConsoleTest.cpp` exercises sync logging, color combinations, switching to async, runtime exceptions, signals, and Windows VEH logging. `EzLogger/tests/FileTest.cpp` currently references legacy `FileLogWorker` APIs and needs migration before enabling `EZLIB_BUILD_TESTS`.
