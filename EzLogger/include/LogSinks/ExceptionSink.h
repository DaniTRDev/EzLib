#ifndef EZLOGGER_EXCEPTIONSINK_H
#define EZLOGGER_EXCEPTIONSINK_H

#include "LogSink.h"

class ExceptionSink : public LogSink
{
  public:
    /**
     * Creates the sink.
     * @param logger
     * @param prefix
     */
    ExceptionSink(ILogger *logger, const LogSegment &prefix);

    /**
     * Destroys the object and detaches any attached signal handler on this thread.
     */
    ~ExceptionSink() override;

    /**
     * Attaches a signal logger to the current THREAD. IMPORTANT NOTE: If a thread calls attachSignalLogger,
     * detachSignalLogger must also be called by this thread. If it is not called during the life of the object,
     * destructor will attempt to call it, so ensure the destructor runs on the same thread.
     */
    void attachSignalLogger();

    /**
     * Detaches signal loggers for this thread. Restores SIG_DFL when the last attached sink detaches.
     */
    void detachSignalLogger();

  private:
    bool m_attachedSignalHandler{false};
};

#define EZLOGGER_LOG_TRY_CATCH(sink, code)                                                                             \
    try                                                                                                                \
    {                                                                                                                  \
        code                                                                                                           \
    }                                                                                                                  \
    catch (const std::exception &ex)                                                                                   \
    {                                                                                                                  \
        LogMessage msg("");                                                                                            \
        msg.add("WARNING: ").colorize(Colors::yellow);                                                                 \
        msg.add("Received C/C++ exception: {}", ex.what());                                                            \
        (sink)->pushLog(std::move(msg));                                                                               \
    }

#endif // EZLOGGER_EXCEPTIONSINK_H
