#ifndef EZLOGGER_ASYNCLOGGER_H
#define EZLOGGER_ASYNCLOGGER_H

#include "Logger.h"
#include <atomic>
#include <condition_variable>

/**
 * A class that represents an asynchronous logger. "Log thread" can be either external (must call AsyncLogger::log)
 * or spawned with spawnThread() (uses a condition-variable-driven std::thread).
 */
class AsyncLogger : public Logger
{
  public:
    /**
     * Creates the object and sets working to true.
     */
    AsyncLogger();

    /**
     * Stops and joins the internal thread (if running) and drains remaining queued messages.
     */
    ~AsyncLogger() override;

    /**
     * Returns true if the internal thread is alive. False otherwise.
     * @return bool
     */
    [[nodiscard]] bool isInternalThreadAlive() const;

    /**
     * Returns true if working.
     * @return bool
     */
    [[nodiscard]] bool isWorking() const;

    /**
     * Blocks until all currently queued messages have been written to the output buffers.
     * If no internal thread is running, drains queued messages synchronously on the calling thread.
     * Returns immediately if called from the internal logging thread to prevent self-deadlock.
     */
    void flush();

    /**
     * Stops the internal thread, drains remaining queued messages, and joins it.
     * Safe to call multiple times or from within the internal thread (returns false on self-join attempt).
     * @return bool
     */
    [[nodiscard]] bool killThread();

    /**
     * @PRE Called by an external logging thread.
     * Dequeues one message under the queue lock, releases the queue lock, and writes it to the output buffers
     * only if working is set to true. Returns true if succeeded, there weren't any messages, or working is false.
     * @param logger
     * @return bool
     */
    static bool log(AsyncLogger *logger);

    /**
     * Pushes a log message to the queue and wakes the internal logging thread.
     * Returns true if succeeded.
     * @param message
     * @return bool
     */
    bool pushLog(LogMessage message) override;

    /**
     * Sets the working state of the async logger and notifies waiting threads.
     * @param state
     */
    void setWorking(bool state);

    /**
     * Spawns the internal logging std::thread if not already running.
     * Safe to call concurrently or repeatedly.
     */
    void spawnThread();

  private:
    /**
     * Dequeues a single message and writes it outside m_queueMutex.
     * @param ignoreWorking When true, drains even if m_working is false (used during shutdown/flush).
     * @return bool
     */
    bool drainOneMessage(bool ignoreWorking);

  private:
    std::atomic<bool> m_isInternalThreadAlive{false}; // Is the internal thread currently running?
    std::atomic<bool> m_working{true};                // Controls whether the async logger processes messages.
    bool m_processingMessage{false};                  // Guarded by m_queueMutex; true while writing a popped message.
    std::mutex m_threadMutex;                         // Guards m_thread lifecycle (spawn/kill/destroy).
    std::mutex m_queueMutex;                          // Guards m_messages and m_processingMessage (never held across I/O).
    std::condition_variable m_cv;                     // Wakes the internal logging thread when work arrives or stops.
    std::condition_variable m_flushCv;                // Wakes flush() callers when queued messages finish writing.
    std::queue<LogMessage> m_messages;
    std::thread m_thread;
};

#endif // EZLOGGER_ASYNCLOGGER_H
