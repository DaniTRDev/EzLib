#ifndef EZLOGGER_WINDOWSEXCEPTIONSINK_H
#define EZLOGGER_WINDOWSEXCEPTIONSINK_H

#include "EzLibCommon.h"
#include "ExceptionSink.h"
#include <atomic>

#ifdef EZLIB_WORKING_WINDOWS

class WindowsExceptionSink : public ExceptionSink
{
  public:
    /**
     * Creates the sink.
     * @param logger
     * @param prefix
     */
    WindowsExceptionSink(ILogger *logger, const LogSegment &prefix);

    /**
     * Destroys the object and detaches VEH/UEF handlers if attached.
     */
    ~WindowsExceptionSink() override;

    /**
     * Attaches a VEH and an UEF to log exceptions for the current PROCESS.
     */
    void attachWindowsLogger();

    /**
     * Detaches the VEH and UEF logger.
     */
    void detachWindowsLogger();

  private:
    /**
     * Handler used to catch exceptions in a WINDOWS process.
     * @param ex
     * @return LONG
     */
    static LONG InternalExceptionLogger(EXCEPTION_POINTERS *ex);

  private:
    static std::atomic<LogSink *> m_internalExceptionLoggerSink;
    void *m_previousUefHandler{nullptr};
    void *m_vehHandler{nullptr};
    bool m_attachedWindowsHandler{false};
};

#endif

#endif // EZLOGGER_WINDOWSEXCEPTIONSINK_H
