#ifndef EZLOGGER_LOGSINK_H
#define EZLOGGER_LOGSINK_H

#include "EzLibCommon.h"
#include "ILogSink.h"
#include "ILogger.h"

/**
 * Represents a basic thread-safe sink of log messages.
 * Debug messages are emitted only when the attached ILogger has debug logging enabled
 * via ILogger::enableDebugLogging() or ILogger::setDebugLogging(true).
 */
class LogSink : public ILogSink
{
  public:
    /**
     * Creates the sink with the given logger and prefix.
     * @param logger
     * @param prefix
     */
    LogSink(ILogger *logger, LogSegment prefix);

    /**
     * Defines an explicit thread-safe copy-constructor.
     * @param copy
     */
    LogSink(const LogSink &copy);

    /**
     * Destroys the object.
     */
    ~LogSink() override;

    /**
     * Pushes a log to the internal logger and returns true if succeeded.
     * @param msg
     * @return bool
     */
    bool pushLog(LogMessage msg) override;

    /**
     * Logs a message with a DEBUG indication if debug logging is enabled on the logger.
     * @param msg
     */
    void logDebug(LogMessage msg) override;

    /**
     * Logs a message with an ERROR indication.
     * @param msg
     */
    void logError(LogMessage msg) override;

    /**
     * Logs a message with an INFO indication.
     * @param msg
     */
    void logInfo(LogMessage msg) override;

    /**
     * Logs a message with a WARNING indication.
     * @param msg
     */
    void logWarn(LogMessage msg) override;

    /**
     * Sets the logger for this sink.
     * @param logger
     */
    void setLogger(class ILogger *logger);

  private:
    mutable std::mutex m_mutex; // Strict leaf lock protecting m_logger and m_prefix.
};

#endif // EZLOGGER_LOGSINK_H
