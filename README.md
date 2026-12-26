<div align="center">

<img src="assets/terminal-logo.svg" alt="Terminal MCP Logo" width="280" />

# Terminal MCP

### Give AI agents the power of the terminal.

A lightweight MCP server that gives AI assistants terminal access through local or Docker-based execution.

[![Python](https://img.shields.io/badge/Python-3.12+-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![MCP](https://img.shields.io/badge/Protocol-MCP-000000?style=for-the-badge)](https://modelcontextprotocol.io/)
[![Docker](https://img.shields.io/badge/Docker-Ready-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![uv](https://img.shields.io/badge/Package_Manager-uv-DE5FE9?style=for-the-badge)](https://docs.astral.sh/uv/)

![Version](https://img.shields.io/badge/version-0.1.0-green)
![Transport](https://img.shields.io/badge/transport-stdio-blue)
![GitHub Stars](https://img.shields.io/github/stars/Shivainfinity12/terminal-mcp)
![GitHub Last Commit](https://img.shields.io/github/last-commit/Shivainfinity12/terminal-mcp)

[Features](#features) •
[Architecture](#architecture) •
[Quick Start](#quick-start) •
[Claude Desktop](#claude-desktop-integration) •
[Docker](#docker) •
[Security](#security) •
[Roadmap](#roadmap)

</div>

---

## Overview

LLMs can suggest terminal commands, but need external tools to execute them. Terminal MCP bridges that gap by exposing shell execution through the [Model Context Protocol (MCP)](https://modelcontextprotocol.io/).

> [!WARNING]
> This server executes arbitrary shell commands. Use it only in trusted development environments. See [Security](#security) before connecting a client.

## Features

- Shell command execution via FastMCP and stdio transport.
- Local execution or Docker-based deployment.
- Configurable working directory and optional persistent Docker workspace.
- Standard output and error capture.
- Integration with Claude Desktop and compatible stdio MCP clients.
- Locked Python dependencies using uv.

## Architecture

### System overview

```mermaid
flowchart LR
    U["User"] --> A["AI assistant / MCP client"]
    A <-->|"MCP · stdio"| S["Terminal MCP"]
    S --> T["run_command"]
    T --> P["Python subprocess.run"]
    P --> E["Shell: host or Docker"]
    E --> W["Configured working directory"]

    classDef client fill:#dbeafe,stroke:#2563eb,color:#172554;
    classDef server fill:#dcfce7,stroke:#16a34a,color:#14532d;
    classDef execution fill:#fef3c7,stroke:#d97706,color:#78350f;
    class A client;
    class S,T server;
    class P,E,W execution;
```

Local and Docker execution are alternative deployment options, not runtime modes selected per tool call.

### Tool execution flow

```mermaid
sequenceDiagram
    actor User
    participant Client as AI Assistant / MCP Client
    participant Server as Terminal MCP
    participant Shell as OS Shell
    User->>Client: Natural language request
    opt Client supports tool approval
        Client->>User: Request permission
        User-->>Client: Approve
    end
    Client->>Server: tools/call run_command
    Server->>Shell: Execute command with configured cwd
    Shell-->>Server: Command output
    Server-->>Client: Tool result
    Client-->>User: Present result
```

Tool approval is handled by the client, not enforced by the server.

## Quick Start

**Requirements:** Python 3.12+, [uv](https://docs.astral.sh/uv/), Git and a compatible MCP client. Docker is optional.

```bash
git clone https://github.com/Shivainfinity12/terminal-mcp.git
cd terminal-mcp
uv sync --frozen
```

Create a dedicated workspace and configure the server.

**Windows (PowerShell)**

```powershell
New-Item -ItemType Directory -Force workspace
$env:DEFAULT_WORKSPACE = (Resolve-Path workspace).Path
uv run --frozen main.py
```

**macOS / Linux**

```bash
mkdir -p workspace
export DEFAULT_WORKSPACE="$(pwd)/workspace"
uv run --frozen main.py
```

The server uses **stdio**, not HTTP; it may appear idle while waiting for an MCP client. No web interface or port is required.

| Environment variable | Description |
| --- | --- |
| `DEFAULT_WORKSPACE` | Existing directory used as the initial working directory. Defaults to /workspace in Docker. |

The local fallback is a machine-specific Windows path. Set the variable explicitly when running locally. A .env file is not required.

## MCP Tool

**`run_command(command: str) → str`**

Accepts a shell command as a required string, executes it with Python's subprocess.run using shell=True and the configured cwd, and returns stdout (or stderr if stdout is empty). Python exceptions are returned as strings.

Example input:

```json
{
  "command": "python --version"
}
```

Each call starts a fresh subprocess. The current implementation does not preserve shell state, return exit codes, stream output or guarantee that a non-empty result means success. When stdout is present, stderr is omitted. Execution is blocking despite the async declaration.

## Claude Desktop Integration

Open claude_desktop_config.json:

- Windows: %APPDATA%\Claude\claude_desktop_config.json
- macOS: ~/Library/Application Support/Claude/claude_desktop_config.json

Add the following configuration, replacing the sample paths with existing absolute paths. If other MCP servers are configured, merge the new entry rather than replacing them.

```json
{
  "mcpServers": {
    "terminal": {
      "command": "uv",
      "args": [
        "run", "--frozen", "--directory",
        "C:\\Projects\\terminal-mcp", "main.py"
      ],
      "env": {
        "DEFAULT_WORKSPACE": "C:\\Projects\\mcp-workspace"
      }
    }
  }
}
```

For macOS, use paths such as /Users/username/projects/terminal-mcp and /Users/username/mcp-workspace. Linux-compatible stdio clients can use corresponding /home/username paths.

The --directory option selects the project's environment and pinned MCP SDK (mcp[cli]<2). If uv is not found, use its absolute executable path.

Fully restart the client, confirm run_command is available, then try a read-only request: **"List the files in my workspace."**

## Docker

Build from the repository root:

```bash
docker build -t terminal-mcp .
```

Create a dedicated directory before mounting it.

**Windows (PowerShell)**

```powershell
New-Item -ItemType Directory -Force workspace
$workspace = (Resolve-Path workspace).Path
docker run -i --rm -v "${workspace}:/workspace" terminal-mcp
```

**macOS / Linux**

```bash
mkdir -p workspace
docker run -i --rm -v "$(pwd)/workspace:/workspace" terminal-mcp
```

- -i keeps stdin open for MCP; do not allocate a TTY with -t.
- --rm removes the stopped container.
- -v maps the host directory to /workspace. Changes to mounted files persist on the host.

### Claude Desktop with Docker

```json
{
  "mcpServers": {
    "terminal-docker": {
      "command": "docker",
      "args": [
        "run", "-i", "--rm", "-v",
        "C:\\Projects\\mcp-workspace:/workspace",
        "terminal-mcp"
      ]
    }
  }
}
```

Use the appropriate absolute host path for your operating system and start Docker before connecting.

### Docker Hub

If the published image is available, pull it instead of building locally:

```bash
docker pull shivainfinity12/terminal-mcp:latest
```

Replace the local image name in the run command or MCP configuration with shivainfinity12/terminal-mcp:latest.

[Docker Hub repository](https://hub.docker.com/r/shivainfinity12/terminal-mcp)

<details>
<summary>Publishing an updated image (maintainers)</summary>

```bash
docker login
docker build -t terminal-mcp .
docker tag terminal-mcp:latest shivainfinity12/terminal-mcp:latest
docker push shivainfinity12/terminal-mcp:latest
```

</details>

## Use Cases

| Ask your AI assistant to… | Linux / Docker | Windows local |
| --- | --- | --- |
| List workspace files | ls -la | dir |
| Show the current directory | pwd | cd |
| Check Python version | python --version | python --version |
| Create a project folder | mkdir demo | mkdir demo |
| Check repository status | git status | git status |
| Run Python tests | python -m pytest | python -m pytest |

Commands depend on the shell, installed executables and permissions. The minimal Docker image does not explicitly install Git, pytest or Node.js. Windows local execution generally uses the Windows command shell.

## Project Structure

```text
terminal-mcp/
├── assets/
│   └── terminal-logo.svg
├── main.py           # MCP server and execution tool
├── pyproject.toml    # Project dependencies
├── uv.lock           # Locked dependencies
├── .python-version   # Python version
├── Dockerfile        # Container image
├── .dockerignore
└── README.md
```

## Security

> [!CAUTION]
> Terminal MCP runs unrestricted shell commands with the privileges of the server process. Do not expose it to untrusted users or public remote clients.

**Current limitations:**

- DEFAULT_WORKSPACE sets only the initial working directory; it is not a filesystem sandbox.
- No command validation, server-side approval, authentication or authorization is implemented.
- No execution timeout, output size limit or application-level resource limits are enforced.
- The Docker image runs as root by default; writable bind mounts allow changes to host files. Network access is not restricted by the supplied configuration.
- Docker adds isolation but does not guarantee a secure sandbox.

**Recommended precautions:**

- Use trusted clients and review commands before approval.
- Prefer dedicated, disposable environments with minimal permissions.
- Mount only necessary files; use read-only mounts when possible. Never mount the entire host filesystem or Docker socket.
- Keep credentials out of the workspace and inherited environment.
- Apply suitable container CPU, memory, process and network restrictions; back up important files.

References: [Python subprocess security](https://docs.python.org/3/library/subprocess.html#security-considerations) · [Docker bind mounts](https://docs.docker.com/engine/storage/bind-mounts/)

## Troubleshooting

<details>
<summary>MCP import error or uv not found</summary>

Run uv sync --frozen from the project directory. Keep the dependency pinned to mcp[cli]<2 and use --directory in the client configuration. Locate uv with where.exe uv on Windows or command -v uv on macOS/Linux, then use its full path.

</details>

<details>
<summary>Invalid workspace path or WinError 267</summary>

Make sure DEFAULT_WORKSPACE points to an existing directory with appropriate permissions. Escape Windows backslashes in JSON (e.g. C:\\Projects\\workspace).

</details>

<details>
<summary>Server changes are not reflected / Docker connection fails</summary>

Completely quit and restart the MCP client, including from the Windows system tray if necessary. Rebuild the image after source changes. Ensure Docker is running, the image and workspace exist, and -i is present without -t.

</details>

<details>
<summary>Empty result or command not found</summary>

Commands may produce no output. The current tool does not return exit codes. Check whether the requested executable is installed in the selected environment.

</details>

## Roadmap

- [ ] Portable workspace initialization
- [ ] Asynchronous command execution
- [ ] Execution timeouts, cancellation and resource limits
- [ ] Structured responses and bounded output
- [ ] Command policies, approval and stronger isolation
- [ ] Persistent sessions and real-time output streaming
- [ ] Automated tests and CI
- [ ] Authenticated remote MCP support

These are proposed improvements, not current features.

## Contributing

Feedback and improvements are welcome. [Open an issue](https://github.com/Shivainfinity12/terminal-mcp/issues) with reproduction steps and non-sensitive error messages.

## License

No project license has been specified. Check the repository's license status before reusing or redistributing the source.

## Author

**[Shiva Infinity](https://github.com/Shivainfinity12)** — Building AI agents, developer tools and MCP-powered applications.

---

<div align="center">

If you find Terminal MCP useful, consider giving the repository a star.

</div>
