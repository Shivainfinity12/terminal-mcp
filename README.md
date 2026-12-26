# Terminal MCP Server

A lightweight [Model Context Protocol (MCP)](https://modelcontextprotocol.io/) server built with `FastMCP` (`mcp` v1.x) that lets MCP clients such as **Claude Desktop** execute shell commands inside a designated workspace directory.

## Tool

### `run_command(command: str) -> str`
Runs a shell command inside `DEFAULT_WORKSPACE` using `subprocess.run(..., shell=True, capture_output=True, text=True)` and returns `stdout` (or `stderr` if `stdout` is empty). Any raised exception is returned as a string.

## Requirements

- **Python** `>=3.12` (`.python-version` is set to `3.12`)
- **[uv](https://docs.astral.sh/uv/)** for dependency management
- **`mcp[cli]<2`** (this server uses `from mcp.server.fastmcp import FastMCP`, which belongs to MCP Python SDK v1.x)
- **Docker** *(optional, for containerized execution)*

## Project Structure

```text
terminal/
├── main.py           # MCP server implementation (stdio transport)
├── pyproject.toml    # Project metadata and dependencies (mcp[cli]<2)
├── uv.lock           # Locked dependency versions
├── .python-version   # Pinned Python version (3.12)
├── Dockerfile        # Container image using python:3.12-slim + uv
├── .dockerignore     # Excludes .venv, .git, and __pycache__
└── README.md
```

## Configuration

The working directory for executed commands is controlled by the `DEFAULT_WORKSPACE` environment variable (no `.env` file is required):

| Environment | Value |
| --- | --- |
| **Docker** | `/workspace` (set via `ENV DEFAULT_WORKSPACE=/workspace` in `Dockerfile`) |
| **Local fallback** | `D:\webD-ai-ml\infinity-progress\Projects\terminal-mcp-tool\workspace` |

You can override it locally by setting `DEFAULT_WORKSPACE` in your OS environment or in the MCP client's `env` config.

## Running Locally

1. Install dependencies:
   ```powershell
   uv sync
   ```
2. Run the server (uses `stdio` transport):
   ```powershell
   uv run main.py
   ```

### Connecting Claude Desktop (Local)

Edit `%APPDATA%\Claude\claude_desktop_config.json` and add the server under `"mcpServers"`:

```json
"terminal": {
  "command": "uv",
  "args": [
    "run",
    "--frozen",
    "--directory",
    "D:\\webD-ai-ml\\infinity-progress\\Projects\\terminal-mcp-tool\\terminal",
    "mcp",
    "run",
    "main.py"
  ]
}
```

> Using `--directory` runs the server directly inside the project's `.venv` (with `mcp<2`), avoiding version conflicts from an unpinned `uv run --with mcp[cli]`. If Claude Desktop cannot find `uv`, use the full path to `uv.exe`.

## Running with Docker

### Build the Image

```powershell
docker build -t terminal-mcp .
```

### Run the Container

Mount your local workspace directory to `/workspace` inside the container:

```powershell
docker run -i --rm -v "D:\webD-ai-ml\infinity-progress\Projects\terminal-mcp-tool\workspace:/workspace" terminal-mcp
```

- `-i` keeps `stdin` open (required for MCP `stdio` transport).
- `--rm` removes the container automatically when it stops.
- `-v <host-path>:/workspace` persists files between container runs.

### Connecting Claude Desktop (Docker)

Add this entry under `"mcpServers"` in `%APPDATA%\Claude\claude_desktop_config.json` (replace `"terminal-mcp"` with `"shivainfinity12/terminal-mcp:latest"` if using the Docker Hub image):

```json
"terminal-docker": {
  "command": "docker",
  "args": [
    "run",
    "-i",
    "--rm",
    "-v",
    "D:\\webD-ai-ml\\infinity-progress\\Projects\\terminal-mcp-tool\\workspace:/workspace",
    "terminal-mcp"
  ]
}
```

### Docker Hub

Pull the published image:

```powershell
docker pull shivainfinity12/terminal-mcp:latest
```

To tag and push an updated build:

```powershell
docker login
docker tag terminal-mcp:latest shivainfinity12/terminal-mcp:latest
docker push shivainfinity12/terminal-mcp:latest
```

## Troubleshooting

- **`ModuleNotFoundError: No module named 'mcp.server.fastmcp'`**: The server is being launched with `mcp` v2.x instead of v1.x. Make sure `pyproject.toml` pins `"mcp[cli]<2"` and Claude Desktop's config uses `--directory <project>` rather than `--with mcp[cli]`.
- **Changes to `main.py` don't take effect in Claude Desktop**: MCP `stdio` servers do not auto-reload. On Windows, fully quit Claude Desktop from the system tray icon (**Quit**) and reopen it.
- **`[WinError 267] The directory name is invalid`**: On Windows, always use raw strings (`r"..."`) or escaped backslashes (`\\`) for paths so sequences like `\t` are not parsed as tab characters.
- **Docker server fails to connect**: Make sure Docker Desktop is running and that `-i` is present in `args`.

## Security Notice

`run_command` executes arbitrary shell commands with `shell=True`. Only use this server with trusted clients, review commands before approving them in Claude Desktop, and prefer running it inside Docker with only a dedicated workspace folder mounted.
