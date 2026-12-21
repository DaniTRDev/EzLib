#ifndef EZLIB_FILEOUTBUFFER_H
#define EZLIB_FILEOUTBUFFER_H

#include "EzLibCommon.h"
#include "IOutLogBuffer.h"

class FileOutLogBuffer : public IOutLogBuffer
{
  public:
    /**
     * Creates a file output buffer targeting the given path.
     * @param path
     */
    explicit FileOutLogBuffer(std::filesystem::path path);

    /**
     * Destroys the object and closes the file stream if open.
     */
    ~FileOutLogBuffer() override;

    /**
     * Closes the file stream. Returns true if succeeded.
     * @return bool
     */
    [[nodiscard]] bool close() override;

    /**
     * Opens the target file stream (truncating existing contents). Returns true if already open or succeeded.
     * @return bool
     */
    [[nodiscard]] bool open() override;

    /**
     * Returns true if the file stream is open.
     * @return bool
     */
    [[nodiscard]] bool opened() const override;

    /**
     * Writes the raw (uncolored) log message followed by a newline to the file stream.
     * Returns true if succeeded.
     * @param message
     * @return bool
     */
    [[nodiscard]] bool write(const LogMessage &message) override;

  private:
    std::filesystem::path m_path;
    std::ofstream m_fileStream;
};

#endif // EZLIB_FILEOUTBUFFER_H
