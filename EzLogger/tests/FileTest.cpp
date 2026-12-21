#include "EzLogger.h"

#include <atomic>
#include <cassert>
#include <fstream>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

int main()
{
    const std::filesystem::path logPath = std::filesystem::temp_directory_path() / "ezlogger_file_test.log";
    std::filesystem::remove(logPath);

    {
        auto sync = std::make_unique<SyncLogger>();
        auto fileBuffer = std::make_unique<FileOutLogBuffer>(logPath);
        if (!fileBuffer->open())
        {
            std::cerr << "Failed to open file buffer at " << logPath << std::endl;
            return 1;
        }
        // Calling open() a second time must be idempotent and not truncate prior contents.
        if (!fileBuffer->open())
        {
            std::cerr << "Second open() call failed" << std::endl;
            return 1;
        }

        sync->addBuffer(std::move(fileBuffer));
        auto sink = sync->createSink<LogSink>(LogSegment("FILE_TEST").colorize(Colors::cyan));

        sink->logInfo(LogMessage("Sync formatted {} {}", "message", 1).colorize(Colors::green));
        sink->logWarn(LogMessage("Warning with {braces} literal"));

        auto async = sync->switchToAsync();
        async->spawnThread();

        constexpr int kThreads = 4;
        constexpr int kMessagesPerThread = 50;
        std::vector<std::thread> workers;
        workers.reserve(kThreads);

        for (int t = 0; t < kThreads; ++t)
        {
            workers.emplace_back([&sink, t]() {
                for (int i = 0; i < kMessagesPerThread; ++i)
                {
                    sink->pushLog(LogMessage("worker {} msg {}", t, i).colorize(Colors::yellow));
                }
            });
        }

        for (auto &w : workers)
            w.join();

        async->flush();
        if (!async->killThread())
        {
            std::cerr << "killThread() returned false" << std::endl;
            return 1;
        }
    }

    std::ifstream in(logPath);
    if (!in.is_open())
    {
        std::cerr << "Failed to reopen log file for verification" << std::endl;
        return 1;
    }

    std::ostringstream ss;
    ss << in.rdbuf();
    in.close();
    const std::string contents = ss.str();

    std::filesystem::remove(logPath);

    if (contents.find('\033') != std::string::npos)
    {
        std::cerr << "File output must not contain ANSI escape sequences" << std::endl;
        return 1;
    }

    if (contents.find("[FILE_TEST] ") == std::string::npos)
    {
        std::cerr << "Expected single-space prefix [FILE_TEST] in file output" << std::endl;
        return 1;
    }

    if (contents.find("Sync formatted message 1") == std::string::npos)
    {
        std::cerr << "Missing sync formatted message" << std::endl;
        return 1;
    }

    if (contents.find("Warning with {braces} literal") == std::string::npos)
    {
        std::cerr << "Missing literal braces message" << std::endl;
        return 1;
    }

    if (contents.find("worker 3 msg 49") == std::string::npos)
    {
        std::cerr << "Missing async worker message" << std::endl;
        return 1;
    }

    std::cout << "FileTest PASSED" << std::endl;
    return 0;
}
