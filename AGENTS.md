# AGENTS.md

Guidance for coding agents and people working in this repository.

## What this is

Standard-library Python package and a small Vulkan probe that let workers on one Linux host share
GPU and host memory: `Manager` and `Lease` for reservations, and the `netix-runtime-supervisor`
command that holds a lease while a child process runs. A lease released too early lets two
workloads overrun the same memory.

## Before you change anything

Read `REVIEWER.md`: it holds the rules a reviewer applies here. Treat every `INV-n` as a
constraint.
The lease and exit code contract is in `runtime/host_manager/README.md`; the client guide is
`docs/INTEGRATION.md`.

## Commands

- `python -m unittest discover -s runtime/host_manager -p 'test_*.py'` runs the reservation and
  supervisor tests; run them on Linux.
- `uv build --wheel --out-dir dist .` builds the wheel.
- `uv pip install --no-deps dist/*.whl` installs it; use a throwaway virtual environment.
- `python -I -m unittest discover -s tests` checks the installed wheel pulls in no model or web
  framework.

- `uv sync --group dev` installs dev tools (ruff, mypy, pytest).
- `uv run ruff check . && uv run ruff format --check . && uv run mypy && uv run pytest` runs the
  linter, formatter check, type checker, and test suite.

## Delivery workflow

- Read `REVIEWER.md` before changing anything: it holds the rules a reviewer applies here.
- Every pull request body has three sections: Summary (what changed and why), Evidence (output
  from running something, not reasoning) and Merge danger (can it be undone by reverting, and
  who is affected if it is wrong).
- This repository is public. Put no customer name, host name, internal repository name or
  internal reasoning in code, commits, issues or pull requests.
- Automated agents never merge, enable auto-merge, push to the default branch or create
  release tags.

## Traps

- Linux is the only supported platform, and the tests use real file locks and processes. A pass on
  another system proves nothing about the memory floor, which reads `/proc/meminfo`.
- Only a held file lock proves a lease is alive. Never decide it from a PID, a timestamp or file age.
- Supervisor exit codes are a client contract; 75 means no capacity or memory.
- CI rejects paths named `models`, `datasets`, `vision_ai` or `.env`, and model or key files such as
  `.pt` and `.pem`. The list is in `.github/workflows/runtime.yml`.
- Runtime dependencies stay empty.
