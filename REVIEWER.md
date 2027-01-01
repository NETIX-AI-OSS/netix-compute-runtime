# Review guide: netix-compute-runtime

## What this is
Public (Apache-2.0) standard-library Python package plus a small C Vulkan probe. It gives client workers cooperative host and GPU memory admission on one Linux host (`Manager`, `Lease`), a supervisor CLI `netix-runtime-supervisor` that holds a lease for the life of a child process, and helpers for env parsing and cancellable waits. It owns no models, data or scheduling. Clients pin a released wheel by URL (some with its sha256) or a source commit and import it directly, so the worst failures are a lease released while a GPU process still runs (two workloads oversubscribe memory), a changed import path or exit code, or model or tenant material leaking into this public repo.

## Map
- `runtime/host_manager/manager.py` `Capacity`, `Request`, `Manager` (`acquire`, `snapshot`, `_guard`, `_live`), `Lease` (`spawn`, fork hook)
- `runtime/host_manager/supervisor.py` CLI `main`, `load_config`, `wait_runtime`, exit codes; `runtime/host_manager/memory.py` `MemAvailable` headroom
- `runtime/host_manager/README.md` the exit code and lease contract; `docs/INTEGRATION.md` client guide
- `netix_compute_runtime/env.py` `env_str`/`env_bool`/`env_int`/`env_float`; `netix_compute_runtime/process.py` `wait_process`, `RuntimeCancelled`
- `native/device_probe.c` built only in the `Dockerfile` image
- Tests: `runtime/host_manager/test_*.py` (colocated, import siblings top level), `tests/test_public_boundary.py`
- CI: `.github/workflows/runtime.yml` (gitleaks, boundary path check, wheel tests on Python 3.11 to 3.15, image build, attested publish on main and tags)

## Invariants
- INV-1 Lease liveness is proven only by a held `fcntl.flock` on the `lease-<uuid>.json` file. No change may treat PID, timestamps or file age as liveness, or unlink a lease file whose lock is held. Why: a stale-looking but live reservation would be stolen and two workloads would share one GPU budget. Check: `rg -n "unlink|getmtime|kill\(.*0\)|pid" runtime/host_manager/manager.py`; `unlink` happens only after a successful non-blocking lock in `_live` or on the failed-create path.
- INV-2 Every read and write of lease files and `capacity.json` happens inside `Manager._guard`. Why: admission and stale cleanup must be serialized or two acquirers both fit. Check: new code touching `self.directory` in `runtime/host_manager/manager.py` runs under `with self._guard(`.
- INV-3 The supervisor releases its lease only after the direct child has exited: the `finally` in `main` kills and waits a still-running child, and `Lease.spawn` passes a dup of the lock fd with `pass_fds` and refuses `shell`, `pass_fds` and `close_fds` overrides. The at-fork hook closes, never `LOCK_UN`s, inherited fds. Why: a released lease with a live GPU process is silent oversubscription. Check: `rg -n "LOCK_UN|pass_fds|close_fds|register_at_fork" runtime/host_manager`; `test_signal_waits_for_runtime_cleanup_and_retains_reservation` and `test_fork_child_cannot_release_parent_reservation` still pass unchanged.
- INV-4 Admission fails closed: a request larger than capacity, a `capacity.json` differing from the caller's `Capacity`, non-integer or bool byte counts, an unreadable or ambiguous `MemAvailable`, all raise. Exclusive requests never coexist with another lease. For `integrated` hosts GPU bytes also count against the system budget (`_fits`). Why: a lenient default admits work the host cannot hold. Check: any edit to `_fits`, `Capacity.__post_init__`, `Request.__post_init__` or `available_bytes`.
- INV-5 `load_config` keeps its checks: `O_NOFOLLOW`, regular file owned by root or the effective user, no group or other write bit, exactly the keys `directory` and `capacity`, an absolute non-symlink directory created `0o700`. Lease and lock files are created `0o600`. Why: a writable config or directory lets another local user rewrite capacity or fake leases. Check: `rg -n "0o022|0o700|0o600|O_NOFOLLOW" runtime/host_manager`.
- INV-6 Supervisor exit codes are a client contract: child code, `128 + signal`, 75 (admission timeout or memory headroom, including a memory stop during execution), 64 (config or request), 126 (filesystem or launch), 2 (argparse). A change updates `runtime/host_manager/README.md` and is a breaking release. Why: clients retry on 75 and treat others as job failures. Check: `rg -n "return (64|75|126)|128 [+-]" runtime/host_manager/supervisor.py` against the README table.
- INV-7 Public import paths stay stable: `runtime.host_manager.manager` (`Manager`, `Capacity`, `Request`, `Lease`, `Cancelled`), `runtime.host_manager.supervisor.load_config`, `netix_compute_runtime.env.*`, `netix_compute_runtime.process` (`wait_process`, `check_cancelled`, `RuntimeCancelled`). The `try: from .manager ... except ImportError: from manager` block in `supervisor.py` stays. Why: clients import these names from the pinned package; the fallback lets colocated tests import siblings. Check: `git diff <base> -- runtime/host_manager/*.py netix_compute_runtime/*.py` removes or renames no public name.
- INV-8 `dependencies = []` in `pyproject.toml`; only the standard library is imported outside tests. Nothing model-, framework- or tenant-specific enters the repo: no `vision_ai`, `models`, `datasets` or `.env` paths, no `.safetensors`, `.gguf`, `.pt`, `.pem`, `.key` files, no worker configuration or customer names. Why: the package is the public boundary; CI's boundary step and `tests/test_public_boundary.py` assert it, and the image smoke test asserts no torch, transformers, django or ultralytics. Check: new imports in changed files; new paths against the `denied` set in `.github/workflows/runtime.yml`.
- INV-9 A release bumps `version` in `pyproject.toml` and `__version__` in `netix_compute_runtime/__init__.py` together, and a published tag and its wheel are never replaced. Why: some clients pin the wheel's sha256, and the README tells users to verify the attestation against a source digest. Check: `rg -n "version" pyproject.toml netix_compute_runtime/__init__.py`.

## Quality checks
- Q-1 New timeouts and grace values are validated finite and non-negative (as in `Manager.__init__`, `acquire`, `main`); waits are bounded and honour the `cancel` event.
- Q-2 Code catching broad exceptions in `supervisor.main` must not print command arguments, environment values or config contents: the CLI promises not to.
- Q-3 Behaviour changes come with a colocated test in `runtime/host_manager/test_*.py` that uses real processes and locks, as the existing ones do, not mocks of `fcntl`.
- Q-4 New CI steps that download tools pin a version and a sha256 for each architecture, like the gitleaks and gh steps; jobs keep `persist-credentials: false` and minimal `permissions`.
- Q-5 Each new source file starts with the `SPDX-License-Identifier: Apache-2.0` line; new third-party material is listed in `THIRD_PARTY_NOTICES.md`.
- Q-6 Docs (`README.md`, `docs/INTEGRATION.md`, `runtime/host_manager/README.md`) change in the same PR as the behaviour they describe.

## Cross-repo contracts
- NETIX client workers pin the GitHub release wheel by URL (some with its sha256) or a source commit, and import the INV-7 names. Any change to those names, to exit codes or to `capacity.json` format needs a new version and a coordinated client bump.
- The image `netix-compute-runtime` on the GitHub container registry is consumed by digest after `gh attestation verify` against `.github/workflows/runtime.yml`; renaming the workflow file breaks every documented verify command.

## Verify
- `python -m unittest discover -s runtime/host_manager -p 'test_*.py'` admission and supervisor tests (Linux only: `fcntl`, `/proc/meminfo`, process groups).
- `uv build --wheel --clear --out-dir dist . && uv run --isolated --no-project --with dist/netix_compute_runtime-*.whl python -I -m unittest discover -s tests` boundary test against the built wheel, in a throwaway environment.

## Do not flag
- Colocated tests importing siblings top level (`from manager import ...`) and the matching `pythonpath` in `pyproject.toml`.
- `runtime/__init__.py` described as a compatibility namespace; `include` in `pyproject.toml` packages only `runtime.host_manager*` on purpose.
- Polling loops with short `time.sleep` in `_guard`, `acquire` and `wait_runtime`: deliberate, there is no blocking lock with timeout.
- `available_bytes` returning `null` in the probe output: heap size is not free memory.
- Multi-line docstrings in module headers; plain `ValueError` used for config errors (mapped to exit 64).
