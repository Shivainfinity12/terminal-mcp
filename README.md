<div align="center">

<img src="assets/terminal-logo.svg" alt="Terminal MCP Logo" width="280" />

# Terminal MCP

### Give AI agents the power of the terminal.

A lightweight Model Context Protocol (MCP) server that enables AI assistants to execute shell commands, interact with files, and automate development workflows through local or Docker-based execution.

[![Python](https://img.shields.io/badge/Python-3.12+-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![MCP](https://img.shields.io/badge/Protocol-MCP-000000?style=for-the-badge)](https://modelcontextprotocol.io/)
[![Docker](https://img.shields.io/badge/Docker-Ready-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![uv](https://img.shields.io/badge/Package_Manager-uv-DE5FE9?style=for-the-badge)](https://docs.astral.sh/uv/)

![Version](https://img.shields.io/badge/version-0.1.0-green)
![Transport](https://img.shields.io/badge/transport-stdio-blue)
![GitHub Stars](https://img.shields.io/github/stars/Shivainfinity12/terminal-mcp)
![GitHub Last Commit](https://img.shields.io/github/last-commit/Shivainfinity12/terminal-mcp)

</div>


<p align="center">
  <a href="#-features">Features</a> •
  <a href="#%EF%B8%8F-tool-reference">Tool Reference</a> •
  <a href="#-project-structure">Structure</a> •
  <a href="#%EF%B8%8F-configuration">Configuration</a> •
  <a href="#-quick-start-local">Local Setup</a> •
  <a href="#-running-with-docker">Docker</a> •
  <a href="#-troubleshooting">Troubleshooting</a> •
  <a href="#-security-notice">Security</a>
</p>

---

<h2 align="center">🎬 Demo</h2>

<p align="center">
  <img src="assets/terminal-mcp-demo.gif" alt="Terminal MCP Demo" width="100%" />
</p>

---

## ✨ Features

- **Simple stdio MCP server** built with `FastMCP` (`mcp` v1.x)
- **Single focused tool** (`run_command`) to run shell commands inside a workspace directory
- **Flexible workspace path** via the `DEFAULT_WORKSPACE` environment variable (no `.env` file needed)
- **Dual execution modes** — run directly with `uv` or isolated inside Docker
- **Docker Hub ready** (`shivainfinity12/terminal-mcp:latest`) with volume-mounted workspace support

---

## 🛠️ Tool Reference

### `run_command(command: str) -> str`

Executes a terminal command inside `DEFAULT_WORKSPACE` via `subprocess.run(command, shell=True, cwd=DEFAULT_WORKSPACE, capture_output=True, text=True)`.

| Parameter | Type | Description |
| --- | --- | --- |
| `command` | `str` | The shell command to execute inside the workspace directory. |

**Returns:** `stdout` if non-empty, otherwise `stderr`. If an exception is raised while executing the command, the error message is returned as a string.

---

## 📁 Project Structure

```text
terminal-mcp/
├── assets/
│   └── terminal-logo.svg   # Project logo
├── main.py                 # MCP server implementation (stdio transport)
├── pyproject.toml          # Project metadata and dependencies (mcp[cli]<2)
├── uv.lock                 # Locked dependency versions
├── .python-version         # Pinned Python version (3.12)
├── Dockerfile              # Container image (python:3.12-slim + uv)
├── .dockerignore           # Excludes .venv, .git, and __pycache__
└── README.md
```

---

## 📋 Requirements

- **Python** `>=3.12` (pinned in `.python-version`)
- **[uv](https://docs.astral.sh/uv/)** for fast, reproducible environment management
- **`mcp[cli]<2`** (uses `from mcp.server.fastmcp import FastMCP`, part of MCP Python SDK v1.x)
- **Docker** *(optional, for containerized execution)*

---

## ⚙️ Configuration

The command working directory is controlled by the `DEFAULT_WORKSPACE` environment variable — **no `.env` file is required**:

| Environment | Value |
| --- | --- |
| **Docker** | `/workspace` (set automatically via `ENV DEFAULT_WORKSPACE=/workspace` in `Dockerfile`) |
| **Local fallback** | `D:\webD-ai-ml\infinity-progress\Projects\terminal-mcp-tool\workspace` |

You can override it locally by setting `DEFAULT_WORKSPACE` in your OS environment or inside your MCP client's `env` block.

---

## 🚀 Quick Start (Local)

1. **Clone the repository:**
   ```powershell
   git clone https://github.com/Shivainfinity12/terminal-mcp.git
   cd terminal-mcp
   ```

2. **Install dependencies with `uv`:**
   ```powershell
   uv sync
   ```

3. **Run the server directly (`stdio` transport):**
   ```powershell
   uv run main.py
   ```

### Connect to Claude Desktop (Local)

Add the following entry under `"mcpServers"` in `%APPDATA%\Claude\claude_desktop_config.json` (on Windows):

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

> **Tip:** Using `--directory` ensures `uv` runs inside this project's `.venv` (with `mcp<2`) instead of pulling `mcp` v2.x from an unpinned `--with mcp[cli]`. If Claude Desktop cannot locate `uv`, replace `"uv"` with the full path to `uv.exe`.

---

## 🐳 Running with Docker

### Build the Image

```powershell
docker build -t terminal-mcp .
```

### Run the Container

Mount your host workspace folder into `/workspace`:

```powershell
docker run -i --rm -v "D:\webD-ai-ml\infinity-progress\Projects\terminal-mcp-tool\workspace:/workspace" terminal-mcp
```

- **`-i`** keeps `stdin` open (required for MCP `stdio` transport).
- **`--rm`** automatically removes the container when it exits.
- **`-v <host-path>:/workspace`** persists files between runs and matches `ENV DEFAULT_WORKSPACE=/workspace`.

### Connect to Claude Desktop (Docker)

Add this entry under `"mcpServers"` in `%APPDATA%\Claude\claude_desktop_config.json` (swap `"terminal-mcp"` for `"shivainfinity12/terminal-mcp:latest"` if using the Docker Hub image):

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

Tag and push a new build:

```powershell
docker login
docker tag terminal-mcp:latest shivainfinity12/terminal-mcp:latest
docker push shivainfinity12/terminal-mcp:latest
```

---

## 🔧 Troubleshooting

| Issue | Cause & Fix |
| --- | --- |
| `ModuleNotFoundError: No module named 'mcp.server.fastmcp'` | Launched with `mcp` v2.x instead of v1.x. Keep `"mcp[cli]<2"` in `pyproject.toml` and use `--directory <project>` in Claude Desktop's config rather than an unpinned `--with mcp[cli]`. |
| Edits to `main.py` don't take effect in Claude Desktop | MCP `stdio` servers do not auto-reload. On Windows, fully quit Claude Desktop from the system tray (**Quit**) and reopen it. |
| `[WinError 267] The directory name is invalid` | Unescaped backslashes in Windows paths (e.g., `\t` parsed as a tab). Always use raw strings (`r"..."`) or double backslashes (`\\`). |
| Docker server fails to connect | Ensure Docker Desktop is running and `-i` is included in `args`. |

---

## 🔒 Security Notice

`run_command` executes arbitrary shell commands with `shell=True`.
- Only connect trusted MCP clients.
- Review commands carefully before approving execution in Claude Desktop.
- Prefer running inside **Docker** with only a dedicated workspace directory mounted to limit host access.

---

<div align="center">

Built with [Model Context Protocol](https://modelcontextprotocol.io/) • [uv](https://docs.astral.sh/uv/) • [Docker](https://www.docker.com/)

</div>
