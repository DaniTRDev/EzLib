#include "OutLogBuffers/ConsoleOutLogBuffer.h"

ConsoleOutLogBuffer::ConsoleOutLogBuffer(std::string_view consoleTitle)
    : m_didConsoleExist(false), m_consoleConfigured(false), m_originalConsoleMode(0), m_originalConsoleOutput(0),
      m_consoleHandle(static_cast<uint64_t>(-1)), m_internalBuffer(nullptr), m_consoleTitle(consoleTitle)
{
}

ConsoleOutLogBuffer::~ConsoleOutLogBuffer()
{
    (void)close();
    m_didConsoleExist = false;
    m_consoleConfigured = false;
    m_originalConsoleMode = 0;
    m_originalConsoleOutput = 0;
    m_consoleHandle = static_cast<uint64_t>(-1);
}

bool ConsoleOutLogBuffer::close()
{
    bool result = true;

#ifdef EZLIB_WORKING_WINDOWS
    if (m_consoleConfigured)
    {
        if (m_consoleHandle != static_cast<uint64_t>(-1))
            SetConsoleMode(HANDLE(m_consoleHandle), m_originalConsoleMode);

        if (m_originalConsoleOutput != 0)
            SetConsoleOutputCP(m_originalConsoleOutput);

        if (m_originalConsoleTitle[0] != '\0')
            SetConsoleTitleA(m_originalConsoleTitle);

        if (!m_didConsoleExist)
            result = FreeConsole() != 0;

        m_consoleConfigured = false;
        m_didConsoleExist = false;
    }
#endif

    if (m_outBuffer.is_open())
        m_outBuffer.close();

    m_internalBuffer = nullptr;
    return result;
}

bool ConsoleOutLogBuffer::open()
{
    if (opened())
        return true;

#if defined(EZLIB_WORKING_WINDOWS) && !defined(EZLIB_DEBUG)
    // Use ATTACH_PARENT_PROCESS to attach to the console that launched the app
    if (m_didConsoleExist = AttachConsole(ATTACH_PARENT_PROCESS); !m_didConsoleExist)
    {
        AllocConsole();
    }

    m_consoleConfigured = true;
    m_consoleHandle = uint64_t(GetStdHandle(STD_OUTPUT_HANDLE));

    if (HANDLE(m_consoleHandle) == INVALID_HANDLE_VALUE)
    {
        close();
        return false;
    }

    GetConsoleMode(HANDLE(m_consoleHandle), (DWORD *)&m_originalConsoleMode);
    m_originalConsoleOutput = GetConsoleOutputCP();
    GetConsoleTitleA(m_originalConsoleTitle, sizeof(m_originalConsoleTitle));

    DWORD newMode = m_originalConsoleMode;
    newMode |= ENABLE_VIRTUAL_TERMINAL_PROCESSING | DISABLE_NEWLINE_AUTO_RETURN;
    newMode &= ~(ENABLE_QUICK_EDIT_MODE); // prevent clicking in terminal from suspending our main thread
    SetConsoleMode(HANDLE(m_consoleHandle), newMode);
    SetConsoleOutputCP(CP_UTF8);

    // Only attempt to set the title if it isn't empty, so we don't accidentally fail.
    if (!m_consoleTitle.empty() && !SetConsoleTitleA(m_consoleTitle.c_str()))
    {
        close();
        return false;
    }

    FILE *fp = nullptr; // Redirect our stdio to the console.
    freopen_s(&fp, "CONOUT$", "w", stdout);
    freopen_s(&fp, "CONOUT$", "w", stderr);
    freopen_s(&fp, "CONIN$", "r", stdin);

    // Clear the error state flags of the C++ standard streams.
    std::cout.clear();
    std::cerr.clear();
    std::cin.clear();

    m_outBuffer.open("CONOUT$", std::ios_base::out | std::ios_base::app);
    m_internalBuffer = m_outBuffer.rdbuf();
#else
    // Debug builds and non-Windows platforms write through std::cout's stream buffer.
    m_internalBuffer = std::cout.rdbuf();
#endif

    if (!m_internalBuffer)
    {
        close();
        return false;
    }

    return true;
}

bool ConsoleOutLogBuffer::opened() const
{
    return m_internalBuffer != nullptr;
}

bool ConsoleOutLogBuffer::write(const LogMessage &message)
{
    if (!m_internalBuffer)
        return false;

    std::string messageData = message.getColouredMessage() + "\n";
    std::streamsize written = m_internalBuffer->sputn(messageData.data(), std::streamsize(messageData.length()));

    m_internalBuffer->pubsync();
    return written == std::streamsize(messageData.length());
}
