#include "Logger.h"

Logger::~Logger()
{
    std::vector<std::shared_ptr<LogSink>> sinksToClear;
    std::vector<std::unique_ptr<IOutLogBuffer>> buffersToClear;

    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::scoped_lock lock(m_mutex);

        for (auto &sink : m_sinks)
        {
            if (sink)
                sink->setLogger(nullptr);
        }

        sinksToClear = std::move(m_sinks);
        buffersToClear = std::move(m_outBuffers);
    }

    // Destroy sinks and buffers after unlocking m_mutex and detaching sinks
    // so sink destructors cannot re-enter this Logger while it is tearing down.
    sinksToClear.clear();
    buffersToClear.clear();
}

bool Logger::isDebugLoggingEnabled() const
{
    return m_debugLog.load(std::memory_order_relaxed);
}

bool Logger::pushLog(LogMessage message)
{
    EzLogger::detail::LockDepthGuard depthGuard;
    std::scoped_lock lock(m_mutex);
    bool result = true;

    for (auto &buffer : m_outBuffers)
    {
        if (!buffer)
        {
            result = false;
            continue;
        }

        try
        {
            if (!buffer->opened() && !buffer->open())
            {
                result = false;
                continue;
            }

            result &= buffer->write(message);
        }
        catch (...)
        {
            result = false;
        }
    }

    return result;
}

void Logger::addBuffer(std::unique_ptr<IOutLogBuffer> buffer)
{
    if (!buffer)
        return;

    EzLogger::detail::LockDepthGuard depthGuard;
    std::scoped_lock lock(m_mutex);
    m_outBuffers.push_back(std::move(buffer));
}

void Logger::enableDebugLogging()
{
    m_debugLog.store(true, std::memory_order_relaxed);
}

void Logger::disableDebugLogging()
{
    m_debugLog.store(false, std::memory_order_relaxed);
}

void Logger::setDebugLogging(bool enabled)
{
    m_debugLog.store(enabled, std::memory_order_relaxed);
}

void Logger::swap(Logger *destination)
{
    if (!destination || destination == this)
        return;

    EzLogger::detail::LockDepthGuard depthGuard;
    std::scoped_lock lock(m_mutex, destination->m_mutex);

    std::swap(m_sinks, destination->m_sinks);
    std::swap(m_outBuffers, destination->m_outBuffers);

    const bool thisDebug = m_debugLog.load(std::memory_order_relaxed);
    const bool destDebug = destination->m_debugLog.exchange(thisDebug, std::memory_order_relaxed);
    m_debugLog.store(destDebug, std::memory_order_relaxed);

    for (auto &sink : m_sinks)
    {
        if (sink)
            sink->setLogger(this);
    }

    for (auto &sink : destination->m_sinks)
    {
        if (sink)
            sink->setLogger(destination);
    }
}

const std::vector<std::shared_ptr<LogSink>> &Logger::getSinks() const
{
    return m_sinks;
}
