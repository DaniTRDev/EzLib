#include "Loggers/AsyncLogger.h"

namespace
{
struct ProcessingGuard
{
    std::mutex &queueMutex;
    bool &processingFlag;
    std::condition_variable &flushCv;

    ~ProcessingGuard() noexcept
    {
        {
            EzLogger::detail::LockDepthGuard depthGuard;
            std::scoped_lock lock(queueMutex);
            processingFlag = false;
        }
        flushCv.notify_all();
    }
};
} // namespace

AsyncLogger::AsyncLogger() = default;

AsyncLogger::~AsyncLogger()
{
    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::unique_lock tLock(m_threadMutex);

        if (m_thread.joinable())
        {
            if (m_thread.get_id() == std::this_thread::get_id())
            {
                m_thread.detach();
            }
            else
            {
                {
                    std::scoped_lock qLock(m_queueMutex);
                    m_working.store(false, std::memory_order_relaxed);
                }
                m_cv.notify_all();
                m_thread.join();
            }
        }
    }

    // Drain any remaining queued messages that were pushed without a running worker thread.
    while (true)
    {
        {
            EzLogger::detail::LockDepthGuard depthGuard;
            std::scoped_lock qLock(m_queueMutex);
            if (m_messages.empty())
                break;
        }

        (void)drainOneMessage(true);
    }
}

bool AsyncLogger::isInternalThreadAlive() const
{
    return m_isInternalThreadAlive.load(std::memory_order_acquire);
}

bool AsyncLogger::isWorking() const
{
    return m_working.load(std::memory_order_acquire);
}

void AsyncLogger::flush()
{
    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::scoped_lock tLock(m_threadMutex);
        if (m_thread.joinable() && m_thread.get_id() == std::this_thread::get_id())
            return; // Avoid self-deadlock if called from the internal logging thread.
    }

    if (m_isInternalThreadAlive.load(std::memory_order_acquire))
    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::unique_lock qLock(m_queueMutex);
        m_flushCv.wait(qLock, [this]() {
            return (m_messages.empty() && !m_processingMessage) ||
                   !m_isInternalThreadAlive.load(std::memory_order_acquire);
        });
    }

    if (!m_isInternalThreadAlive.load(std::memory_order_acquire))
    {
        while (true)
        {
            {
                EzLogger::detail::LockDepthGuard depthGuard;
                std::scoped_lock qLock(m_queueMutex);
                if (m_messages.empty())
                    break;
            }

            (void)drainOneMessage(true);
        }
    }
}

bool AsyncLogger::killThread()
{
    EzLogger::detail::LockDepthGuard depthGuard;
    std::unique_lock tLock(m_threadMutex);

    if (!m_thread.joinable())
    {
        m_isInternalThreadAlive.store(false, std::memory_order_release);
        return true;
    }

    if (m_thread.get_id() == std::this_thread::get_id())
        return false; // Prevent self-join deadlock.

    {
        std::scoped_lock qLock(m_queueMutex);
        m_working.store(false, std::memory_order_relaxed);
    }
    m_cv.notify_all();
    m_thread.join();

    {
        std::scoped_lock qLock(m_queueMutex);
        m_working.store(true, std::memory_order_relaxed);
    }

    return !m_isInternalThreadAlive.load(std::memory_order_acquire);
}

bool AsyncLogger::drainOneMessage(bool ignoreWorking)
{
    LogMessage message;

    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::scoped_lock qLock(m_queueMutex);

        if ((!ignoreWorking && !m_working.load(std::memory_order_relaxed)) || m_messages.empty())
            return true;

        m_messages.front().moveTo(message);
        m_messages.pop();
        m_processingMessage = true;
    }

    ProcessingGuard guard{m_queueMutex, m_processingMessage, m_flushCv};

    try
    {
        return Logger::pushLog(std::move(message));
    }
    catch (...)
    {
        return false;
    }
}

bool AsyncLogger::log(AsyncLogger *logger)
{
    if (!logger)
        return false;

    return logger->drainOneMessage(false);
}

bool AsyncLogger::pushLog(LogMessage message)
{
    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::scoped_lock lock(m_queueMutex);
        m_messages.push(std::move(message));
    }

    m_cv.notify_one();
    return true;
}

void AsyncLogger::spawnThread()
{
    EzLogger::detail::LockDepthGuard depthGuard;
    std::scoped_lock tLock(m_threadMutex);

    if (m_thread.joinable())
    {
        if (m_isInternalThreadAlive.load(std::memory_order_acquire))
            return; // Only allow 1 active instance of the worker thread.

        m_thread.join(); // Reap a finished thread before spawning a new one.
    }

    {
        std::scoped_lock qLock(m_queueMutex);
        m_working.store(true, std::memory_order_relaxed);
        m_isInternalThreadAlive.store(true, std::memory_order_release);
    }

    static auto threadFunc = [](AsyncLogger *logger) {
        while (true)
        {
            {
                EzLogger::detail::LockDepthGuard innerDepthGuard;
                std::unique_lock lock(logger->m_queueMutex);
                logger->m_cv.wait(lock, [logger]() {
                    return !logger->m_messages.empty() || !logger->m_working.load(std::memory_order_relaxed);
                });

                if (logger->m_messages.empty() && !logger->m_working.load(std::memory_order_relaxed))
                    break;
            }

            (void)logger->drainOneMessage(true);
        }

        {
            EzLogger::detail::LockDepthGuard innerDepthGuard;
            std::scoped_lock lock(logger->m_queueMutex);
            logger->m_isInternalThreadAlive.store(false, std::memory_order_release);
        }
        logger->m_flushCv.notify_all();
    };

    try
    {
        m_thread = std::thread(threadFunc, this);
    }
    catch (...)
    {
        std::scoped_lock qLock(m_queueMutex);
        m_isInternalThreadAlive.store(false, std::memory_order_release);
        m_flushCv.notify_all();
        throw;
    }
}

void AsyncLogger::setWorking(bool state)
{
    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::scoped_lock lock(m_queueMutex);
        m_working.store(state, std::memory_order_relaxed);
    }

    m_cv.notify_all();
}
