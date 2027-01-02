# NETIX Compute Runtime

Apache-2.0 infrastructure for running **client-owned workloads** on workers. The
Python package has no runtime dependencies; the Linux image adds a Vulkan device
probe. It coordinates resource reservations and process lifetimes across clients.

```mermaid
flowchart TB
    subgraph Client[Client implementation]
        Agent[Worker agent: authentication and job scheduling]
        Workload[Client executable: models, training and inference]
        Assets[Client data, weights and checkpoints]
    end
    subgraph Runtime[NETIX Compute Runtime]
        Probe[Vulkan device discovery]
        Supervisor[Process supervisor]
        Admission[Shared host and GPU reservations]
    end
    Device[Physical accelerator and host memory]
    Agent -->|inspect inventory| Probe
    Agent -->|command and resource estimate| Supervisor
    Supervisor -->|acquire lease before launch| Admission
    Supervisor -->|launch, cancel and wait| Workload
    Assets <--> Workload
    Workload -->|client-selected Vulkan or CUDA engine| Device
    Probe --> Device
```

## Ownership

| Runtime owns | Clients retain, including on workers |
| --- | --- |
| Physical device discovery | Backend selection and device qualification |
| Cooperative host/GPU memory admission | Models, architectures, weights and resource estimates |
| Process supervision and cancellation | Training data, pipelines, prompts, rewards and use cases |
| Lease lifetime and memory-pressure stop | Checkpoints, results and quality evaluation |
| Versioned package and base image | Authentication, job queues, deployment and fleet promotion |

The runtime neither implements model execution nor downloads models. Moving a job
to a worker does not move its implementation or data into the public library.

## Get started

Use Python 3.15 or newer on Linux, with [uv](https://docs.astral.sh/uv/). Download and verify a release before installation:

```sh
gh release download v0.2.0 --repo NETIX-AI-OSS/netix-compute-runtime \
  --pattern 'netix_compute_runtime-0.2.0-py3-none-any.whl'
gh attestation verify netix_compute_runtime-0.2.0-py3-none-any.whl \
  --repo NETIX-AI-OSS/netix-compute-runtime \
  --source-ref refs/tags/v0.2.0 \
  --signer-workflow NETIX-AI-OSS/netix-compute-runtime/.github/workflows/runtime.yml
uv tool install ./netix_compute_runtime-0.2.0-py3-none-any.whl
netix-runtime-supervisor --help
```

To import the Python interfaces, add the wheel to your own uv project with
`uv add ./netix_compute_runtime-0.2.0-py3-none-any.whl`.

See the [integration guide](docs/INTEGRATION.md) for the shared host configuration,
container setup and Python interfaces. The [admission reference](runtime/host_manager/README.md)
describes accounting, lease lifetime and exit codes.

## Scope and development

Admission is cooperative, single-host and single-accelerator. It does not enforce
quotas against untrusted processes, schedule jobs, or establish model accuracy.
See [supported platforms](docs/SUPPORTED_PLATFORMS.md) for qualification limits.

```sh
uv build --wheel --clear --out-dir dist .
uv run --isolated --no-project --with dist/netix_compute_runtime-*.whl \
  python -m unittest discover -s runtime/host_manager -p 'test_*.py'
uv run --isolated --no-project --with dist/netix_compute_runtime-*.whl \
  python -I -m unittest discover -s tests
```

CI scans secrets, tests the installed wheel and builds a model-free image on
self-hosted runners. Main/tag builds publish attested artifacts; releases do not
deploy to devices. Read the [license](LICENSE),
[third-party notices](THIRD_PARTY_NOTICES.md) and
[contribution guide](CONTRIBUTING.md).
