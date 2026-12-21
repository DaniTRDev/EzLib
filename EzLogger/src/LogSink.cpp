#include "LogSink.h"

LogSink::LogSink(ILogger *logger, LogSegment prefix)
{
    this->m_logger = logger;
    this->m_prefix = std::move(prefix);
}

LogSink::LogSink(const LogSink &copy)
{
    EzLogger::detail::LockDepthGuard depthGuard;
    std::scoped_lock lock(copy.m_mutex);
    this->m_logger = copy.m_logger;
    this->m_prefix = copy.m_prefix;
}

LogSink::~LogSink()
{
    EzLogger::detail::LockDepthGuard depthGuard;
    std::scoped_lock lock(m_mutex);
    m_logger = nullptr;
    m_prefix = LogSegment("");
}

bool LogSink::pushLog(LogMessage msg)
{
    ILogger *logger = nullptr;

    {
        // Keep LogSink::m_mutex as a strict leaf lock so we never hold it
        // while acquiring Logger::m_mutex or AsyncLogger::m_queueMutex.
        EzLogger::detail::LockDepthGuard depthGuard;
        std::scoped_lock lock(m_mutex);

        if (!m_logger)
            return false;

        logger = m_logger;
        msg.setPrefix(m_prefix);
    }

    return logger->pushLog(std::move(msg));
}

void LogSink::setLogger(ILogger *logger)
{
    EzLogger::detail::LockDepthGuard depthGuard;
    std::scoped_lock lock(m_mutex);
    m_logger = logger;
}

void LogSink::logDebug(LogMessage msg)
{
    ILogger *logger = nullptr;

    {
        EzLogger::detail::LockDepthGuard depthGuard;
        std::scoped_lock lock(m_mutex);
        logger = m_logger;
    }

    if (!logger || !logger->isDebugLoggingEnabled())
        return;

    msg.setPrefix(LogSegment("DEBUG ").colorize(Colors::blue));
    pushLog(std::move(msg));
}

void LogSink::logError(LogMessage msg)
{
    msg.setPrefix(LogSegment("ERROR ").colorize(Colors::red));
    pushLog(std::move(msg));
}

void LogSink::logInfo(LogMessage msg)
{
    msg.setPrefix(LogSegment("INFO ").colorize(Colors::cyan));
    pushLog(std::move(msg));
}

void LogSink::logWarn(LogMessage msg)
{
    msg.setPrefix(LogSegment("WARNING ").colorize(Colors::yellow));
    pushLog(std::move(msg));
}
