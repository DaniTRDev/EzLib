#include "LogSinks/ExceptionSink.h"

#ifdef EZLIB_WORKING_WINDOWS
#include <io.h>
#endif

namespace
{
thread_local LogSink *t_threadSignalSink = nullptr;
thread_local bool t_inSignalHandler = false;
std::atomic<int> g_signalHandlerRefCount{0};

struct SignalGuard
{
    SignalGuard() noexcept
    {
        t_inSignalHandler = true;
    }
    ~SignalGuard() noexcept
    {
        t_inSignalHandler = false;
    }
};

void writeLockFreeStderr(const char *text, size_t length) noexcept
{
#ifdef EZLIB_WORKING_WINDOWS
    (void)_write(2, text, static_cast<unsigned int>(length));
#elif defined(EZLIB_WORKING_UNIX)
    (void)::write(2, text, length);
#else
    (void)text;
    (void)length;
#endif
}

const char *signalToString(int sig) noexcept
{
    switch (sig)
    {
    case SIGABRT:
        return "SIGABRT";
    case SIGFPE:
        return "SIGFPE";
    case SIGILL:
        return "SIGILL";
    case SIGINT:
        return "SIGINT";
    case SIGSEGV:
        return "SIGSEGV";
    case SIGTERM:
        return "SIGTERM";
    default:
        return "UNKNOWN_SIGNAL";
    }
}

void signalLoggerHandler(int sig)
{
    if (t_inSignalHandler)
        return;

    SignalGuard guard;
    LogSink *sink = t_threadSignalSink;
    if (!sink)
        return;

    // Avoid self-deadlock if the signal interrupted a thread already holding a logger/sink mutex.
    if (EzLogger::detail::t_lockDepth > 0)
    {
        constexpr char kMsg[] = "[EzLogger] Signal received while logger lock is held on current thread.\n";
        writeLockFreeStderr(kMsg, sizeof(kMsg) - 1);
        return;
    }

    try
    {
        uint64_t threadId = static_cast<uint64_t>(OsDependant::GetThreadId());
        LogMessage msg("");
        msg.add("ERROR: ").colorize(Colors::red);
        msg.add("Received signal: ");
        msg.add("{} ", signalToString(sig)).colorize(Colors::red);
        msg.add("from thread: ");
        msg.add("0x{:X}", threadId).colorize(Colors::blue);

        sink->pushLog(std::move(msg));
    }
    catch (...)
    {
        // Never throw out of a signal handler.
    }
}
} // namespace

ExceptionSink::ExceptionSink(ILogger *logger, const LogSegment &prefix)
    : LogSink(logger, prefix), m_attachedSignalHandler(false)
{
}

ExceptionSink::~ExceptionSink()
{
    this->pushLog(LogMessage("").add("Shutting down sink: ").add(m_prefix.getText()));
    detachSignalLogger();
}

void ExceptionSink::attachSignalLogger()
{
    if (m_attachedSignalHandler)
        return;

    t_threadSignalSink = this;

    if (g_signalHandlerRefCount.fetch_add(1, std::memory_order_acq_rel) == 0)
    {
        std::signal(SIGABRT, signalLoggerHandler);
        std::signal(SIGFPE, signalLoggerHandler);
        std::signal(SIGILL, signalLoggerHandler);
        std::signal(SIGINT, signalLoggerHandler);
        std::signal(SIGSEGV, signalLoggerHandler);
        std::signal(SIGTERM, signalLoggerHandler);
    }

    m_attachedSignalHandler = true;
}

void ExceptionSink::detachSignalLogger()
{
    if (!m_attachedSignalHandler)
        return;

    if (t_threadSignalSink == this)
        t_threadSignalSink = nullptr;

    if (g_signalHandlerRefCount.fetch_sub(1, std::memory_order_acq_rel) == 1)
    {
        std::signal(SIGABRT, SIG_DFL);
        std::signal(SIGFPE, SIG_DFL);
        std::signal(SIGILL, SIG_DFL);
        std::signal(SIGINT, SIG_DFL);
        std::signal(SIGSEGV, SIG_DFL);
        std::signal(SIGTERM, SIG_DFL);
    }

    m_attachedSignalHandler = false;
}
