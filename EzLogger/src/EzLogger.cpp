#include "EzLogger.h"

namespace EzLogger
{
std::unique_ptr<SyncLogger> createSyncLogger(std::string_view consoleTitle, std::filesystem::path filePath)
{
    std::unique_ptr<ConsoleOutLogBuffer> consoleBuff = std::make_unique<ConsoleOutLogBuffer>(consoleTitle);
    std::unique_ptr<SyncLogger> sync = std::make_unique<SyncLogger>();

    if (!consoleBuff->open())
    {
        throw std::runtime_error("Could not open console buffer");
    }

    sync->addBuffer(std::move(consoleBuff));

    if (!filePath.empty())
    {
        std::unique_ptr<FileOutLogBuffer> fileBuff = std::make_unique<FileOutLogBuffer>(filePath);
        if (fileBuff->open())
        {
            sync->pushLog(LogMessage("Opened log file at {}", filePath.string()));
            sync->addBuffer(std::move(fileBuff));
        }
        else
        {
            sync->pushLog(LogMessage("Could not open out log file at {}", filePath.string()));
        }
    }

    return sync;
}
} // namespace EzLogger
