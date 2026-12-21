#include "LogSinks/WindowsExceptionSink.h"

#ifdef EZLIB_WORKING_WINDOWS

namespace
{
thread_local bool t_inWindowsExceptionHandler = false;

struct WindowsExceptionGuard
{
    WindowsExceptionGuard() noexcept
    {
        t_inWindowsExceptionHandler = true;
    }
    ~WindowsExceptionGuard() noexcept
    {
        t_inWindowsExceptionHandler = false;
    }
};

const char *exceptionCodeToString(DWORD code) noexcept
{
    switch (code)
    {
    case EXCEPTION_ACCESS_VIOLATION:
        return "EXCEPTION_ACCESS_VIOLATION";
    case EXCEPTION_ARRAY_BOUNDS_EXCEEDED:
        return "EXCEPTION_ARRAY_BOUNDS_EXCEEDED";
    case EXCEPTION_BREAKPOINT:
        return "EXCEPTION_BREAKPOINT";
    case EXCEPTION_DATATYPE_MISALIGNMENT:
        return "EXCEPTION_DATATYPE_MISALIGNMENT";
    case EXCEPTION_FLT_DENORMAL_OPERAND:
        return "EXCEPTION_FLT_DENORMAL_OPERAND";
    case EXCEPTION_FLT_DIVIDE_BY_ZERO:
        return "EXCEPTION_FLT_DIVIDE_BY_ZERO";
    case EXCEPTION_FLT_INEXACT_RESULT:
        return "EXCEPTION_FLT_INEXACT_RESULT";
    case EXCEPTION_FLT_INVALID_OPERATION:
        return "EXCEPTION_FLT_INVALID_OPERATION";
    case EXCEPTION_FLT_OVERFLOW:
        return "EXCEPTION_FLT_OVERFLOW";
    case EXCEPTION_FLT_STACK_CHECK:
        return "EXCEPTION_FLT_STACK_CHECK";
    case EXCEPTION_FLT_UNDERFLOW:
        return "EXCEPTION_FLT_UNDERFLOW";
    case EXCEPTION_ILLEGAL_INSTRUCTION:
        return "EXCEPTION_ILLEGAL_INSTRUCTION";
    case EXCEPTION_IN_PAGE_ERROR:
        return "EXCEPTION_IN_PAGE_ERROR";
    case EXCEPTION_INT_DIVIDE_BY_ZERO:
        return "EXCEPTION_INT_DIVIDE_BY_ZERO";
    case EXCEPTION_INT_OVERFLOW:
        return "EXCEPTION_INT_OVERFLOW";
    case EXCEPTION_INVALID_DISPOSITION:
        return "EXCEPTION_INVALID_DISPOSITION";
    case EXCEPTION_NONCONTINUABLE_EXCEPTION:
        return "EXCEPTION_NONCONTINUABLE_EXCEPTION";
    case EXCEPTION_PRIV_INSTRUCTION:
        return "EXCEPTION_PRIV_INSTRUCTION";
    case EXCEPTION_SINGLE_STEP:
        return "EXCEPTION_SINGLE_STEP";
    case EXCEPTION_STACK_OVERFLOW:
        return "EXCEPTION_STACK_OVERFLOW";
    case DBG_CONTROL_C:
        return "DBG_CONTROL_C";
    default:
        return "UNKNOWN_EXCEPTION";
    }
}
} // namespace

std::atomic<LogSink *> WindowsExceptionSink::m_internalExceptionLoggerSink{nullptr};

WindowsExceptionSink::WindowsExceptionSink(ILogger *logger, const LogSegment &prefix)
    : ExceptionSink(logger, prefix), m_previousUefHandler(nullptr), m_vehHandler(nullptr),
      m_attachedWindowsHandler(false)
{
}

WindowsExceptionSink::~WindowsExceptionSink()
{
    detachWindowsLogger();
}

void WindowsExceptionSink::attachWindowsLogger()
{
    if (m_attachedWindowsHandler)
        return;

    LogSink *expected = nullptr;
    if (!m_internalExceptionLoggerSink.compare_exchange_strong(expected, this, std::memory_order_acq_rel))
    {
        this->pushLog(LogMessage("")
                          .add("Sink: ")
                          .add(m_prefix.getText())
                          .add(" tried to attach a VEH and an UEF logger and there's one already"));
        return;
    }

    m_vehHandler =
        AddVectoredContinueHandler(1, (PVECTORED_EXCEPTION_HANDLER)&WindowsExceptionSink::InternalExceptionLogger);

    m_previousUefHandler = (void *)SetUnhandledExceptionFilter(
        (LPTOP_LEVEL_EXCEPTION_FILTER)&WindowsExceptionSink::InternalExceptionLogger);

    m_attachedWindowsHandler = true;
}

void WindowsExceptionSink::detachWindowsLogger()
{
    if (!m_attachedWindowsHandler)
        return;

    if (m_vehHandler)
    {
        RemoveVectoredContinueHandler(m_vehHandler);
        m_vehHandler = nullptr;
    }

    SetUnhandledExceptionFilter((LPTOP_LEVEL_EXCEPTION_FILTER)m_previousUefHandler);
    m_previousUefHandler = nullptr;

    LogSink *expected = this;
    m_internalExceptionLoggerSink.compare_exchange_strong(expected, nullptr, std::memory_order_acq_rel);

    m_attachedWindowsHandler = false;
}

LONG WindowsExceptionSink::InternalExceptionLogger(EXCEPTION_POINTERS *ex)
{
    if (t_inWindowsExceptionHandler || !ex || !ex->ExceptionRecord)
        return EXCEPTION_CONTINUE_SEARCH;

    WindowsExceptionGuard guard;
    LogSink *sink = m_internalExceptionLoggerSink.load(std::memory_order_acquire);
    if (!sink)
        return EXCEPTION_CONTINUE_SEARCH;

    // Avoid self-deadlock if the exception occurred while the faulting thread holds a logger/sink mutex.
    if (EzLogger::detail::t_lockDepth > 0)
    {
        OutputDebugStringA("[EzLogger] Windows exception occurred while logger lock is held on current thread.\n");
        return EXCEPTION_CONTINUE_SEARCH;
    }

    try
    {
        LogMessage msg("");
        msg.add("ERROR: ").colorize(Colors::red);
        msg.add("Received exception: ");
        msg.add("{} ", exceptionCodeToString(ex->ExceptionRecord->ExceptionCode)).colorize(Colors::red);
        msg.add("at: ");
        msg.add("0x{:X}", size_t(ex->ExceptionRecord->ExceptionAddress)).colorize(Colors::blue);

        sink->pushLog(std::move(msg));
    }
    catch (...)
    {
        // Never throw out of an exception handler.
    }

    return EXCEPTION_CONTINUE_SEARCH;
}

#endif
