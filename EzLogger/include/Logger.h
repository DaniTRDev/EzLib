#ifndef EZLOGGER_LOGGER_H
#define EZLOGGER_LOGGER_H

#include "ILogger.h"
#include "IOutLogBuffer.h"
#include "LogMessage/LogMessage.h"
#include "LogSink.h"

/**
 * A class Logger that defines the log method for the ILogger interface. This will log to our own IOutLogBuffer(s).
 *
 * Lock hierarchy: AsyncLogger::m_threadMutex -> Logger::m_mutex -> AsyncLogger::m_queueMutex -> LogSink::m_mutex.
 * Although this logger is not async, a mutex is needed to ensure that if different threads call pushLog there won't
 * be any error because of shared execution.
 */
class Logger : public ILogger
{
  public:
    /**
     * Destroys the object after detaching all owned sinks.
     */
    ~Logger() override;

    /**
     * Sends the log to the out buffers. If a write or open to any of the buffers fails, function will return false.
     * Writing WON'T be stopped if any of the buffers returns false or throws because they are independent.
     * If a buffer is not opened, this instance will try to open it.
     * @param message
     * @return bool
     */
    bool pushLog(LogMessage message) override;

    /**
     * Returns true if debug logging is enabled.
     * @return bool
     */
    [[nodiscard]] bool isDebugLoggingEnabled() const override;

    /**
     * Adds the buffer to the out buffer list. Null buffers are ignored.
     * @param buffer
     */
    void addBuffer(std::unique_ptr<IOutLogBuffer> buffer);

    /**
     * Enables debug logging.
     */
    void enableDebugLogging() override;

    /**
     * Disables debug logging.
     */
    void disableDebugLogging() override;

    /**
     * Sets whether debug logging is enabled for this logger.
     * @param enabled
     */
    void setDebugLogging(bool enabled) override;

    /**
     * Swaps sinks, out buffers, and debug logging state with destination in a deadlock-free manner.
     * Safe to call concurrently as a.swap(&b) and b.swap(&a).
     * @param destination
     */
    void swap(Logger *destination);

    /**
     * Creates a sink of given type with given arguments. This might be converted into a "SinkFactory" in a future.
     * IMPORTANT: An ILogger pointer is passed as the FIRST parameter.
     * @tparam LogSinkT
     * @tparam SinkArgs
     * @param args
     * @return std::shared_ptr<LogSinkT>
     */
    template <typename LogSinkT, typename... SinkArgs>
        requires std::is_base_of_v<LogSink, LogSinkT>
    [[nodiscard]] std::shared_ptr<LogSinkT> createSink(SinkArgs &&...args)
    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::scoped_lock lock(m_mutex);
        std::shared_ptr<LogSinkT> ptr = std::make_shared<LogSinkT>(this, std::forward<SinkArgs>(args)...);

        m_sinks.push_back(ptr);
        return ptr;
    }

    /**
     * Returns the vector of created sinks for this logger.
     * Caller must ensure external synchronization if mutating sinks concurrently.
     * @return const std::vector<std::shared_ptr<LogSink>> &
     */
    [[nodiscard]] const std::vector<std::shared_ptr<LogSink>> &getSinks() const;

  private:
    std::atomic<bool> m_debugLog{false};
    mutable std::mutex m_mutex;
    std::vector<std::shared_ptr<LogSink>> m_sinks;
};

#endif // EZLOGGER_LOGGER_H
