# shunz-api 🐚

**shunz-api** is a lightweight and fast **UNZip API** service written entirely in Bash. It provides a simple HTTP interface to extract ZIP archives and retrieve file contents as base64-encoded data.

## Features

*   **Pure Bash:** No heavy dependencies, runs on any system with a standard shell and `unzip`.
*   **Lightweight:** Minimal overhead, suitable for containerized environments.
*   **Container-Ready:** Perfect for self-hosting.

## Prerequisites

*   `bash` (v4.0+)
*   `unzip` command-line utility
*   `socat` for HTTP server functionality
*   `base64` utility
*   `file` command (for MIME type detection)

## Quick Start

```bash
docker run --name shunz-api -d -p 8080:8080 agrrh/shunz-api:latest
```

The API will be available at `http://localhost:8080`

## API Endpoints

### `POST /unzip`

Extracts a uploaded ZIP file and returns file contents as base64-encoded data.

**Form Parameter:** `archive` - The ZIP file to extract (multipart/form-data).

**Response Format:**
```json
{
  "success": boolean,
  "errors": [string],
  "files": [
    {
      "name": "example.txt",
      "extension": "txt",
      "size": 1234,
      "data": "base64-encoded-content"
    }
  ]
}
```

**Example using curl:**

```bash
curl -X POST -F "archive=@test.zip" \
  http://localhost:8080/unzip
```

For password-protected archives:

```bash
curl -X POST -F "archive=@encrypted.zip" \
  -H "X-Password: mySecretPassword123" \
  http://localhost:8080/unzip
```

**Notes:**

- Maximum file size per request: 10MB (configurable in script)
- Files larger than 1MB will have their `data` field omitted (configurable)
- Binary files are safely base64-encoded
- Empty directories are not included in the response

## Deployment

### Docker Deployment

```bash
docker run --name shunz-api -d -p 8080:8080 agrrh/shunz-api:latest
```

## Configuration

Edit `shunz.sh` to adjust:

- `TEMP_DIR_PATTERN`: Temporary extraction directory (default: `/tmp/tmp.shunz_XXXXXX`)
- `MAX_REQUEST_SIZE`: Maximum upload size (default: `10485760` = 10MB)
- `MAX_FILE_SIZE_FOR_DATA`: Files larger than this won't include base64 data (default: `1048576` = 1MB)

## Security Considerations

⚠️ **This tool is designed for trusted/internal environments.**

- **No Authentication:** Implement API gateway, firewall rules, or reverse proxy with auth
- **Resource Limits:** Set appropriate size limits for your environment
- **ZIP Bombs:** No built-in protection against archive bombs
- **Temporary Files:** Cleaned up after each request, but consider disk space monitoring

## Contributing

Issues and pull requests are welcome. Please ensure any changes maintain compatibility with the defined JSON response format.

## License

[WTFPL License](LICENSE.md)
