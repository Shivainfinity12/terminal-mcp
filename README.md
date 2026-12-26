<div align="center">

<img src="assets/terminal-logo.svg" alt="Terminal MCP Logo" width="280" />

# Terminal MCP

### Give AI agents the power of the terminal.

A lightweight Model Context Protocol (MCP) server that enables
AI assistants to execute shell commands, interact with files,
and automate development workflows through local or
Docker-based execution.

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

Large Language Models can generate terminal commands,
but they cannot execute those commands without access
to external tools.

**Terminal MCP bridges this gap.**

Built using FastMCP and the Model Context Protocol,
Terminal MCP exposes shell command execution as an MCP tool,
allowing compatible AI assistants to interact with an
execution environment using natural language.

Instead of manually copying commands from an AI assistant
and executing them in a terminal, users can connect
Terminal MCP and allow their assistant to invoke commands
directly.

Terminal MCP supports two execution environments:

- **Local execution** — Commands run on the host machine.
- **Docker execution** — Commands run inside a container
  with an optional mounted workspace.

> [!WARNING]
> Terminal MCP executes arbitrary shell commands.
> It is designed for trusted local development and
> experimentation, not untrusted or multi-user workloads.
> Read the [security limitations](#security) before use.

## Features

| Feature | Description |
| --- | --- |
| Shell execution | Execute shell commands through an MCP tool. |
| MCP integration | Connect with Claude Desktop or another compatible stdio MCP client. |
| Configurable workspace | Set the command's initial working directory using an environment variable. |
| Docker support | Execute commands inside a Docker container. |
| Persistent files | Preserve workspace files across container runs using a bind mount. |
| Output capture | Return standard output or standard error to the MCP client. |
| Lightweight implementation | Minimal Python server built using the MCP SDK. |
| Dependency management | Reproducible dependency installation using uv and uv.lock. |

## Architecture

### System Overview

```mermaid
flowchart TD
    U["User"] -->|"Natural language request"| HOST["AI Assistant / MCP Host"]
    HOST --> CLIENT["MCP Client"]

    CLIENT <-->|"MCP over stdio"| SERVER["Terminal MCP Server"]

    SERVER --> TOOL["run_command(command)"]
    TOOL --> EXEC["Python subprocess.run()"]

    EXEC --> MODE{"Deployment environment"}

    MODE -->|"Local"| LOCAL["Host operating system"]
    MODE -->|"Docker"| CONTAINER["Docker container"]

    LOCAL --> FS["Configured working directory"]
    CONTAINER --> MOUNT["/workspace"]

    FS -.->|"Command output"| EXEC
    MOUNT -.->|"Command output"| EXEC

    EXEC -.-> SERVER

    classDef client fill:#dbeafe,stroke:#2563eb,color:#172554;
    classDef server fill:#dcfce7,stroke:#16a34a,color:#14532d;
    classDef execution fill:#fef3c7,stroke:#d97706,color:#78350f;

    class HOST,CLIENT client;
    class SERVER,TOOL server;
    class EXEC,LOCAL,CONTAINER,FS,MOUNT execution;
```

Local and Docker execution are alternative deployment
configurations. The server does not dynamically switch
between environments during an individual tool call.

### Tool Execution Flow

```mermaid
sequenceDiagram
    actor User
    participant AI as AI Assistant
    participant Client as MCP Client
    participant MCP as Terminal MCP
    participant Shell as Operating System Shell

    User->>AI: List files in my workspace
    AI->>Client: Request terminal tool invocation

    opt Client supports user approval
        Client->>User: Request permission
        User-->>Client: Approve
    end

    Client->>MCP: tools/call run_command
    MCP->>Shell: Execute command with configured cwd
    Shell-->>MCP: stdout / stderr
    MCP-->>Client: Return command output
    Client-->>AI: Tool result
    AI-->>User: Present the result
```

User approval is a client-side capability.
The current server does not enforce its own approval policy.

## Technology Stack

| Technology | Purpose |
| --- | --- |
| Python 3.12+ | Core server implementation |
| FastMCP | MCP server and tool registration |
| MCP Python SDK v1.x | Model Context Protocol integration |
| subprocess | Shell command execution |
| uv | Python dependency and environment management |
| Docker | Container-based execution |
| stdio | Communication between the MCP client and server |
| JSON-RPC | MCP message format |

The project uses FastMCP from the MCP Python SDK:

```python
from mcp.server.fastmcp import FastMCP
```

It does not require the separately distributed `fastmcp` package.

## Quick Start

### Prerequisites

Make sure you have the following installed:

- [Python 3.12 or newer](https://www.python.org/downloads/)
- [uv](https://docs.astral.sh/uv/getting-started/installation/)
- [Git](https://git-scm.com/)
- An MCP-compatible client, such as Claude Desktop
- [Docker](https://www.docker.com/) — optional

### 1. Clone the repository

```bash
git clone https://github.com/Shivainfinity12/terminal-mcp.git
cd terminal-mcp
```

### 2. Install dependencies

```bash
uv sync --frozen
```

The project's dependencies are defined in `pyproject.toml`
and locked in `uv.lock`.

The MCP SDK dependency is constrained to v1.x:

```toml
dependencies = [
    "mcp[cli]<2",
]
```

### 3. Configure your workspace

Create a dedicated directory for files that you want
Terminal MCP to work with.

**Windows — PowerShell**

```powershell
New-Item -ItemType Directory -Force workspace
$env:DEFAULT_WORKSPACE = (Resolve-Path workspace).Path
```

**macOS / Linux**

```bash
mkdir -p workspace
export DEFAULT_WORKSPACE="$(pwd)/workspace"
```

> The current implementation contains a machine-specific
> Windows fallback path. Always configure DEFAULT_WORKSPACE
> when running locally on another machine.

### 4. Start the MCP server

```bash
uv run --frozen main.py
```

The server uses `stdio` transport.

It communicates through standard input and standard output
rather than exposing an HTTP endpoint or browser interface.

The server may appear idle when launched directly from
a terminal because it is waiting for MCP protocol messages.

To use its tools interactively, connect it to an MCP client.

## Configuration

### Environment Variables

| Variable | Description | Docker default |
| --- | --- | --- |
| `DEFAULT_WORKSPACE` | Initial working directory for executed commands | `/workspace` |

The workspace directory must exist before commands
are executed.

Environment variables can be configured through:

- The operating system environment.
- The MCP client's server configuration.
- Docker environment variables.

No `.env` file is required.

The project's current local fallback is machine-specific.
Explicit configuration is recommended on all operating systems.

> [!IMPORTANT]
> DEFAULT_WORKSPACE sets the initial working directory.
> It does not restrict shell commands to that directory
> or prevent access to files elsewhere.

## Available MCP Tools

Terminal MCP currently exposes one tool.

### `run_command`

Executes a shell command using Python's `subprocess.run()`.

#### Tool Signature

```python
async def run_command(command: str) -> str
```

#### Parameters

| Parameter | Type | Required | Description |
| --- | --- | --- | --- |
| `command` | `string` | Yes | The shell command to execute. |

#### Example Tool Input

```json
{
  "command": "python --version"
}
```

#### Execution

The current implementation uses:

```python
result = subprocess.run(
    command,
    shell=True,
    cwd=DEFAULT_WORKSPACE,
    capture_output=True,
    text=True
)
```

Each invocation starts a new subprocess with the configured
workspace as its initial working directory.

#### Return Value

The tool returns a string according to the following behavior:

| Condition | Returned value |
| --- | --- |
| Standard output is not empty | `stdout` |
| Standard output is empty | `stderr` |
| Both streams are empty | Empty string |
| Python exception occurs | Exception converted to a string |

#### Illustrative Output

```text
Python 3.12.x
```

The exact output depends on the execution environment.

#### Current Tool Limitations

- Command execution is blocking, despite the async declaration.
- Exit codes are not included in the response.
- stderr is omitted when stdout is non-empty.
- Commands have no configured execution timeout.
- Output is buffered in memory without an explicit size limit.
- Commands are not streamed in real time.
- Shell state is not preserved between tool calls.
- Commands are not validated against an access policy.

A returned string alone does not reliably indicate whether
a command completed successfully.

## Claude Desktop Integration

Terminal MCP can be connected to Claude Desktop using
its MCP server configuration.

### Configuration File

**Windows**

```text
%APPDATA%\Claude\claude_desktop_config.json
```

**macOS**

```text
~/Library/Application Support/Claude/claude_desktop_config.json
```

Open the configuration file in a text editor.

### Local Server Configuration

Add the following entry under `mcpServers`.

#### Windows

```json
{
  "mcpServers": {
    "terminal": {
      "command": "uv",
      "args": [
        "run",
        "--frozen",
        "--directory",
        "C:\\Projects\\terminal-mcp",
        "main.py"
      ],
      "env": {
        "DEFAULT_WORKSPACE": "C:\\Projects\\mcp-workspace"
      }
    }
  }
}
```

#### macOS / Linux-style paths

```json
{
  "mcpServers": {
    "terminal": {
      "command": "uv",
      "args": [
        "run",
        "--frozen",
        "--directory",
        "/home/username/projects/terminal-mcp",
        "main.py"
      ],
      "env": {
        "DEFAULT_WORKSPACE": "/home/username/mcp-workspace"
      }
    }
  }
}
```

On macOS, replace `/home/username` with your actual
home directory, typically `/Users/username`.

Make sure both directory paths exist and replace the
example values with absolute paths on your machine.

If your configuration already contains other MCP servers,
merge the new `terminal` entry into the existing `mcpServers`
object rather than replacing it.

### Why use `--directory`?

Using `uv run --directory` ensures that the command runs
within the Terminal MCP project's environment.

This helps avoid dependency conflicts caused by launching
the server from another directory or installing an
unconstrained version of the MCP SDK.

If Claude Desktop cannot locate the `uv` executable,
use its absolute path in the `command` field.

### Connecting to the Server

1. Save your MCP configuration.
2. Completely restart Claude Desktop.
3. Check whether the `terminal` server is connected.
4. Confirm that the `run_command` tool is available.
5. Try a read-only command first.

Example prompt:

> Show me the files in my configured workspace.

Review the command carefully before authorizing execution,
if the client offers an approval prompt.

## Docker

Docker allows Terminal MCP to run inside a container
instead of directly on the host operating system.

The container uses:

- `python:3.12-slim` as its base image.
- uv for dependency installation and execution.
- The project's locked Python dependencies.
- `/app` as the application directory.
- `/workspace` as the default command working directory.

### Docker Architecture

```mermaid
flowchart LR
    CLIENT["MCP Client"]

    subgraph HOST["Host Machine"]
        FILES["Dedicated host workspace"]

        subgraph DOCKER["Docker Container"]
            MCP["Terminal MCP Server"]
            SHELL["Container Shell"]
            WORKSPACE["/workspace"]

            MCP --> SHELL
            SHELL --> WORKSPACE
        end

        FILES <-->|"Bind mount"| WORKSPACE
    end

    CLIENT <-->|"stdio"| MCP
```

Docker provides separation from the host environment,
but mounted files remain accessible to the container.
It is not a complete security sandbox.

### Build the Image

From the repository's root directory:

```bash
docker build -t terminal-mcp .
```

### Run the Container

Create a dedicated host workspace first.

#### Windows — PowerShell

```powershell
New-Item -ItemType Directory -Force workspace
$workspace = (Resolve-Path workspace).Path

docker run -i --rm -v "${workspace}:/workspace" terminal-mcp
```

#### macOS / Linux

```bash
mkdir -p workspace

docker run -i --rm \
    -v "$(pwd)/workspace:/workspace" \
    terminal-mcp
```

### Docker Arguments

| Argument | Purpose |
| --- | --- |
| `-i` | Keeps standard input open for MCP communication. |
| `--rm` | Removes the container when it stops. |
| `-v` | Maps a dedicated host directory to the container workspace. |
| `terminal-mcp` | The local Docker image name. |

Files stored in the mounted workspace persist on the host
after the container is removed.

Changes made through the mounted directory also affect
the corresponding host files.

Avoid allocating a TTY with `-t` for MCP stdio transport.

### Connect Claude Desktop with Docker

```json
{
  "mcpServers": {
    "terminal-docker": {
      "command": "docker",
      "args": [
        "run",
        "-i",
        "--rm",
        "-v",
        "C:\\Projects\\mcp-workspace:/workspace",
        "terminal-mcp"
      ]
    }
  }
}
```

For macOS or Linux, replace the mount argument with an
absolute path appropriate for your machine.

For example:

```text
/Users/username/mcp-workspace:/workspace
```

Make sure Docker is running before starting the MCP client.

### Docker Hub

Docker Hub repository:

[shivainfinity12/terminal-mcp](https://hub.docker.com/r/shivainfinity12/terminal-mcp)

If the published image is available, you can pull it
instead of building the image locally.

```bash
docker pull shivainfinity12/terminal-mcp:latest
```

Run the published image:

```bash
docker run -i --rm \
    -v "$(pwd)/workspace:/workspace" \
    shivainfinity12/terminal-mcp:latest
```

You can also use the published image name instead of
`terminal-mcp` in your MCP client configuration.

### Publishing an Updated Image

For maintainers:

```bash
docker login

docker build -t terminal-mcp .

docker tag terminal-mcp:latest \
    shivainfinity12/terminal-mcp:latest

docker push shivainfinity12/terminal-mcp:latest
```

## Use Cases

Terminal MCP can be used as an execution tool for
AI-powered development and automation workflows.

### 1. File and Directory Management

Ask your AI assistant to:

- Inspect files in a dedicated workspace.
- Create project directories.
- Organize non-sensitive generated files.
- Read or create development-related files.

### 2. Development Automation

- Inspect installed software and dependencies.
- Run development commands.
- Execute Python scripts.
- Check Git repository status.
- Run automated tests when testing tools are installed.

### 3. AI Agent Workflows

Terminal MCP can serve as an execution layer for
MCP-compatible AI agents.

Potential integrations include:

- AI coding assistants.
- Custom MCP clients.
- Agent-based development workflows.
- Developer productivity tools.
- Personal AI environments.

These are possible use cases, not separate integrations
implemented by this repository.

### Example Prompts and Commands

| Natural Language Request | Linux / Docker | Windows Local |
| --- | --- | --- |
| List workspace files | `ls -la` | `dir` |
| Show the current directory | `pwd` | `cd` |
| Check Python version | `python --version` | `python --version` |
| Create a project folder | `mkdir demo` | `mkdir demo` |
| Display a file | `cat notes.txt` | `type notes.txt` |
| Check Git status | `git status` | `git status` |
| Run Python tests | `python -m pytest` | `python -m pytest` |

Commands depend on the operating system, available shell,
installed software and permissions.

Local Windows commands generally execute using the Windows
command shell, even if the MCP server was launched from
PowerShell.

The default Docker image does not explicitly install
Git, pytest, Node.js or other development tools.

### Illustrative Interaction

```text
User:
    Check my Python version.

AI Assistant:
    I will use Terminal MCP to check the Python version.

Tool:
    run_command

Arguments:
    {"command": "python --version"}

Illustrative Result:
    Python 3.12.x

AI Assistant:
    The execution environment is using Python 3.12.
```

This is an example interaction, not a recorded execution
or benchmark of the server.

## Project Structure

```text
terminal-mcp/
│
├── main.py
│   └── MCP server and terminal execution tool
│
├── pyproject.toml
│   └── Project metadata and dependencies
│
├── uv.lock
│   └── Locked Python dependencies
│
├── .python-version
│   └── Preferred Python version
│
├── Dockerfile
│   └── Docker image configuration
│
├── .dockerignore
│   └── Files excluded from Docker build context
│
└── README.md
    └── Documentation
```

## Security

> [!CAUTION]
> Terminal MCP intentionally provides arbitrary shell
> command execution. Never expose this server to
> untrusted users, clients or automated inputs.

### Current Security Model

| Security Control | Current Status |
| --- | --- |
| Configurable working directory | Available |
| Container-based execution | Available |
| Command allowlist | Not implemented |
| Command validation | Not implemented |
| Server-side execution approval | Not implemented |
| Execution timeout | Not implemented |
| Output size limits | Not implemented |
| Non-root Docker user | Not configured |
| Network restrictions | Not configured |
| Authentication and authorization | Not implemented |
| Application-level audit logging | Not implemented |
| Enforced filesystem sandbox | Not implemented |

### Important Limitations

**Local execution**

Commands execute with the privileges of the user running
the MCP server.

Setting `cwd=DEFAULT_WORKSPACE` does not prevent a command
from accessing files outside the workspace.

**Docker execution**

The current Dockerfile does not configure a non-root user.

Commands can access mounted files and other resources
available to the container. The supplied bind mounts are
writable by default.

Docker reduces direct exposure to the host but does not
automatically provide complete isolation.

**Command execution**

The server uses `shell=True` and does not restrict the
commands accepted by the tool.

Commands can therefore modify accessible files, start
processes, access available environment variables and
make network requests when permitted by the environment.

**Availability**

Commands can consume CPU, memory and disk resources
or run indefinitely because the server does not currently
enforce execution and output limits.

### Recommended Safety Practices

- Use the server only with trusted MCP clients.
- Review commands before authorizing their execution.
- Prefer a dedicated, disposable development environment.
- Mount only the specific files that are required.
- Use read-only mounts for inspection tasks when possible.
- Never mount your entire home directory or host filesystem.
- Do not mount the Docker daemon socket.
- Do not store API keys or sensitive credentials in the workspace.
- Avoid executing commands with administrator privileges.
- Restrict container network access when it is unnecessary.
- Configure resource limits for container execution.
- Back up important files before enabling write operations.
- Do not expose this implementation as a public remote MCP server.

Terminal MCP is currently intended for experimentation
and trusted development workflows.

References:

- [Python subprocess security considerations](https://docs.python.org/3/library/subprocess.html#security-considerations)
- [Docker bind mounts](https://docs.docker.com/engine/storage/bind-mounts/)

## Troubleshooting

### MCP SDK import error

```text
ModuleNotFoundError: No module named 'mcp.server.fastmcp'
```

Possible causes include an incompatible MCP SDK version
or launching the server from the wrong Python environment.

Make sure `pyproject.toml` contains:

```toml
"mcp[cli]<2"
```

Then synchronize the project environment:

```bash
uv sync --frozen
```

Use the configured project directory when launching
the server from Claude Desktop.

### Invalid workspace directory

```text
[WinError 267] The directory name is invalid
```

Check that:

- `DEFAULT_WORKSPACE` is configured.
- The workspace directory exists.
- The server has permission to access the directory.
- Windows paths are correctly escaped in JSON.

Correct JSON path example:

```json
{
  "DEFAULT_WORKSPACE": "C:\\Projects\\workspace"
}
```

When defining Windows paths directly in Python, use raw
strings or properly escaped backslashes.

### Claude Desktop cannot find uv

Locate your uv installation.

**Windows**

```powershell
where.exe uv
```

**macOS / Linux**

```bash
command -v uv
```

Use the absolute executable path in the MCP configuration.

### Changes to main.py are not reflected

MCP stdio servers do not automatically reload source code.

Completely quit and restart the MCP client.

On Windows, you may need to quit Claude Desktop from
the system tray rather than simply closing its window.

If using a locally built Docker image, rebuild the image
before restarting the client.

### Docker server fails to connect

Verify that:

- Docker is running.
- The Docker image exists.
- The `-i` argument is included.
- The workspace mount path is correct.
- No TTY is being allocated.
- The host workspace directory exists.

Check locally available images:

```bash
docker images
```

### Command returns an empty result

Some commands do not produce standard output or
standard error.

The current implementation may return an empty string
even when a command has completed.

Exit codes and structured success information are planned
improvements.

### Command not found

The requested executable may not be installed
in the execution environment.

The Docker image is intentionally minimal and may not
contain all development utilities available on your host.

## Roadmap

### Core Server

- [x] FastMCP server implementation.
- [x] Shell command execution.
- [x] Configurable command working directory.
- [x] Standard output and error capture.
- [x] Local stdio transport.
- [x] Claude Desktop configuration examples.
- [x] Docker container configuration.
- [x] Locked dependency management.
- [ ] Portable default workspace initialization.
- [ ] Structured command execution responses.
- [ ] Exit code and execution duration reporting.

### Security and Reliability

- [ ] Non-blocking subprocess execution.
- [ ] Configurable execution timeouts.
- [ ] Process termination and cancellation.
- [ ] Bounded command output.
- [ ] Command validation and access policies.
- [ ] Server-side approval mechanisms.
- [ ] Non-root container execution.
- [ ] CPU, memory and process limits.
- [ ] Stronger filesystem isolation.
- [ ] Network access policies.

### Advanced Features

- [ ] Persistent terminal sessions.
- [ ] Real-time command output streaming.
- [ ] Multiple workspace management.
- [ ] Execution history and audit logging.
- [ ] Automated tests and CI/CD workflows.
- [ ] Authenticated remote MCP support.
- [ ] Additional MCP client integration examples.

Unchecked items are proposed improvements and are not
features of the current implementation.

## Contributing

Feedback, bug reports and feature suggestions are welcome.

If you discover an issue or have an improvement in mind,
open an issue describing:

- The problem or proposed feature.
- Your operating system.
- Your execution environment: local or Docker.
- Steps to reproduce the problem.
- Relevant non-sensitive error messages.

[Open an Issue](https://github.com/Shivainfinity12/terminal-mcp/issues)

For security-related problems, avoid posting sensitive
credentials, private paths or exploit details publicly.

## License

A project license has not yet been specified in this
documentation.

Review the repository's license status before
redistributing or reusing the source code.

## Author

**Shiva Infinity**

Building AI agents, developer tools and MCP-powered
applications.

[![GitHub](https://img.shields.io/badge/GitHub-Shivainfinity12-181717?style=for-the-badge&logo=github)](https://github.com/Shivainfinity12)

---

<div align="center">

**Terminal MCP**

Connecting AI intelligence with terminal execution.

If you find this project useful, consider giving the
repository a star.

</div>
