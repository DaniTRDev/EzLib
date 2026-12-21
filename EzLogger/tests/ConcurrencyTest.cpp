#include "EzLogger.h"

#include <atomic>
#include <iostream>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace
{
struct SharedMessages
{
    std::mutex mutex;
    std::vector<std::string> lines;
};

class MemoryOutLogBuffer : public IOutLogBuffer
{
  public:
    explicit MemoryOutLogBuffer(std::shared_ptr<SharedMessages> storage) : m_storage(std::move(storage))
    {
    }

    [[nodiscard]] bool close() override
    {
        m_open = false;
        return true;
    }

    [[nodiscard]] bool open() override
    {
        m_open = true;
        return true;
    }

    [[nodiscard]] bool opened() const override
    {
        return m_open;
    }

    [[nodiscard]] bool write(const LogMessage &message) override
    {
        if (!m_open)
            return false;

        std::scoped_lock lock(m_storage->mutex);
        m_storage->lines.push_back(message.getRawMessage());
        return true;
    }

  private:
    bool m_open{false};
    std::shared_ptr<SharedMessages> m_storage;
};

class FailingOutLogBuffer : public IOutLogBuffer
{
  public:
    [[nodiscard]] bool close() override
    {
        return true;
    }

    [[nodiscard]] bool open() override
    {
        return false;
    }

    [[nodiscard]] bool opened() const override
    {
        return false;
    }

    [[nodiscard]] bool write(const LogMessage &) override
    {
        return false;
    }
};

bool testAbbaSwapAndPush()
{
    auto storageA = std::make_shared<SharedMessages>();
    auto storageB = std::make_shared<SharedMessages>();

    SyncLogger loggerA;
    SyncLogger loggerB;
    loggerA.addBuffer(std::make_unique<MemoryOutLogBuffer>(storageA));
    loggerB.addBuffer(std::make_unique<MemoryOutLogBuffer>(storageB));

    auto sinkA = loggerA.createSink<LogSink>(LogSegment("A"));
    auto sinkB = loggerB.createSink<LogSink>(LogSegment("B"));

    std::atomic<bool> stop{false};
    std::vector<std::thread> threads;

    for (int i = 0; i < 4; ++i)
    {
        threads.emplace_back([&, i]() {
            while (!stop.load(std::memory_order_relaxed))
            {
                if (i % 2 == 0)
                    sinkA->pushLog(LogMessage("ping"));
                else
                    sinkB->pushLog(LogMessage("pong"));
            }
        });
    }

    // Exercise opposite swap directions concurrently with active pushLog calls.
    std::thread swapper([&]() {
        for (int i = 0; i < 200; ++i)
            loggerB.swap(&loggerA);
    });

    for (int i = 0; i < 200; ++i)
        loggerA.swap(&loggerB);

    swapper.join();
    stop.store(true, std::memory_order_relaxed);
    for (auto &t : threads)
        t.join();

    return true;
}

bool testSwitchToAsyncPreservesDebugFlag()
{
    auto storage = std::make_shared<SharedMessages>();
    SyncLogger sync;
    sync.addBuffer(std::make_unique<MemoryOutLogBuffer>(storage));
    sync.enableDebugLogging();

    if (!sync.isDebugLoggingEnabled())
        return false;

    auto async = sync.switchToAsync();
    if (!async->isDebugLoggingEnabled())
        return false;

    async->disableDebugLogging();
    if (async->isDebugLoggingEnabled())
        return false;

    async->setDebugLogging(true);
    return async->isDebugLoggingEnabled();
}

bool testAsyncBurstFlushAndPrefix()
{
    auto storage = std::make_shared<SharedMessages>();
    AsyncLogger async;
    async.addBuffer(std::make_unique<MemoryOutLogBuffer>(storage));
    auto sink = async.createSink<LogSink>(LogSegment("ASYNC_OK"));

    async.spawnThread();
    // Calling spawnThread() again must be a safe no-op.
    async.spawnThread();

    constexpr int kThreads = 4;
    constexpr int kPerThread = 200;
    std::vector<std::thread> workers;

    for (int t = 0; t < kThreads; ++t)
    {
        workers.emplace_back([&sink, t]() {
            for (int i = 0; i < kPerThread; ++i)
                sink->pushLog(LogMessage("t{} m{}", t, i));
        });
    }

    for (auto &w : workers)
        w.join();

    async.flush();

    if (!async.killThread())
        return false;

    // Rapid spawn/destroy without sleeping must not hit std::terminate.
    async.spawnThread();
    if (!async.killThread())
        return false;

    std::scoped_lock lock(storage->mutex);
    if (storage->lines.size() != kThreads * kPerThread)
    {
        std::cerr << "Expected " << (kThreads * kPerThread) << " async lines, got " << storage->lines.size()
                  << std::endl;
        return false;
    }

    for (const auto &line : storage->lines)
    {
        if (line.rfind("[ASYNC_OK] ", 0) != 0)
        {
            std::cerr << "Missing expected prefix on line: " << line << std::endl;
            return false;
        }
    }

    return true;
}

bool testDestructionSafety()
{
    std::shared_ptr<LogSink> danglingSink;
    std::shared_ptr<ExceptionSink> danglingExceptionSink;

    {
        auto storage = std::make_shared<SharedMessages>();
        SyncLogger logger;
        logger.addBuffer(std::make_unique<MemoryOutLogBuffer>(storage));
        danglingSink = logger.createSink<LogSink>(LogSegment("DANGLE"));
        danglingExceptionSink = logger.createSink<ExceptionSink>(LogSegment("EX"));
    }

    // After Logger is destroyed, sinks must be detached and safely return false.
    if (danglingSink->pushLog(LogMessage("should not crash")))
        return false;

    if (danglingExceptionSink->pushLog(LogMessage("should not crash")))
        return false;

    return true;
}

bool testIndependentBuffersAndLiterals()
{
    auto storage = std::make_shared<SharedMessages>();
    SyncLogger logger;
    logger.addBuffer(std::make_unique<FailingOutLogBuffer>());
    logger.addBuffer(std::make_unique<MemoryOutLogBuffer>(storage));

    auto sink = logger.createSink<LogSink>(LogSegment("LIT"));
    const bool ok = sink->pushLog(LogMessage("literal {with} braces"));

    // First buffer failed to open, so overall return is false, yet buffer #2 must still receive the message.
    if (ok)
        return false;

    std::scoped_lock lock(storage->mutex);
    if (storage->lines.size() != 1 || storage->lines[0] != "[LIT] literal {with} braces")
    {
        std::cerr << "Unexpected raw message output" << std::endl;
        return false;
    }

    return true;
}

bool testExceptionSinkSignalAndWindowsRoundTrip()
{
    auto storage = std::make_shared<SharedMessages>();
    SyncLogger logger;
    logger.addBuffer(std::make_unique<MemoryOutLogBuffer>(storage));

    auto exSink = logger.createSink<ExceptionSink>(LogSegment("SIG"));
    exSink->attachSignalLogger();
    std::raise(SIGINT);
    exSink->detachSignalLogger();

    {
        std::scoped_lock lock(storage->mutex);
        if (storage->lines.empty())
        {
            std::cerr << "Signal handler did not log SIGINT" << std::endl;
            return false;
        }
    }

#ifdef EZLIB_WORKING_WINDOWS
    auto winSink = logger.createSink<WindowsExceptionSink>(LogSegment("WIN"));
    winSink->attachWindowsLogger();
    winSink->detachWindowsLogger();
    // Second attach/detach must succeed cleanly even when previous UEF was nullptr.
    winSink->attachWindowsLogger();
    winSink->detachWindowsLogger();
#endif

    return true;
}
} // namespace

int main()
{
    if (!testAbbaSwapAndPush())
    {
        std::cerr << "FAIL: testAbbaSwapAndPush" << std::endl;
        return 1;
    }
    if (!testSwitchToAsyncPreservesDebugFlag())
    {
        std::cerr << "FAIL: testSwitchToAsyncPreservesDebugFlag" << std::endl;
        return 1;
    }
    if (!testAsyncBurstFlushAndPrefix())
    {
        std::cerr << "FAIL: testAsyncBurstFlushAndPrefix" << std::endl;
        return 1;
    }
    if (!testDestructionSafety())
    {
        std::cerr << "FAIL: testDestructionSafety" << std::endl;
        return 1;
    }
    if (!testIndependentBuffersAndLiterals())
    {
        std::cerr << "FAIL: testIndependentBuffersAndLiterals" << std::endl;
        return 1;
    }
    if (!testExceptionSinkSignalAndWindowsRoundTrip())
    {
        std::cerr << "FAIL: testExceptionSinkSignalAndWindowsRoundTrip" << std::endl;
        return 1;
    }

    std::cout << "ConcurrencyTest PASSED" << std::endl;
    return 0;
}
