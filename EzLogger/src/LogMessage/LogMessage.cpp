#include "LogMessage/LogMessage.h"

LogMessage::LogMessage(const std::string &msg)
{
    add(msg);
}

LogMessage::LogMessage(const char *msg)
{
    add(msg);
}

LogMessage::LogMessage() : m_prefix()
{
}

bool LogMessage::isEmpty() const
{
    return m_segments.empty();
}

LogMessage &LogMessage::add(const LogMessage &other)
{
    std::copy(other.m_segments.begin(), other.m_segments.end(), std::back_inserter(m_segments));
    return *this;
}

LogMessage &LogMessage::add(const std::string &content)
{
    m_segments.emplace_back(content);
    return *this;
}

LogMessage &LogMessage::add(const char *content)
{
    m_segments.emplace_back(content);
    return *this;
}

LogMessage &LogMessage::setPrefix(LogSegment prefix)
{
    if (m_prefix.isInitialized())
    {
        m_segments.insert(m_segments.begin(), std::move(m_prefix)); // Move the old prefix to the message itself.
    }

    m_prefix = std::move(prefix);
    return *this;
}

void LogMessage::moveTo(LogMessage &other)
{
    other.m_prefix = std::move(m_prefix);
    other.m_segments = std::move(m_segments);
}

std::string LogMessage::getColouredMessage() const
{
    auto prefixStr = m_prefix.getColorized();
    std::string result;

    if (!prefixStr.empty())
    {
        // LogMessage has a prefix, include it.
        result += std::format("[{}] ", prefixStr);
    }

    for (auto &segment : m_segments)
    {
        // Append the segment with its color.
        result += segment.getColorized();
    }

    return result;
}

std::string LogMessage::getRawMessage() const
{
    auto prefixStr = m_prefix.getText();
    std::string result;

    if (!prefixStr.empty())
    {
        // LogMessage has a prefix, include it.
        result += std::format("[{}] ", prefixStr);
    }

    for (auto &segment : m_segments)
    {
        // Append the segment text without colors.
        result += segment.getText();
    }

    return result;
}
