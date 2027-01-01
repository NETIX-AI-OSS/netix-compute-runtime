FROM debian:bookworm-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e AS probe
RUN apt-get update && apt-get install -y --no-install-recommends gcc libc6-dev libvulkan-dev && rm -rf /var/lib/apt/lists/*
COPY native/device_probe.c /build/device_probe.c
RUN gcc -Wall -Wextra -Werror /build/device_probe.c -lvulkan -o /build/netix-vulkan-device-probe

FROM python:3.15-slim-bookworm@sha256:703fe652e2a2e47adbeaad9e7513221004a80f013c7c2e01a5ddccf2854c43cc
LABEL org.opencontainers.image.source="https://github.com/NETIX-AI-OSS/netix-compute-runtime"
LABEL org.opencontainers.image.licenses="Apache-2.0"
RUN apt-get update && apt-get install -y --no-install-recommends libvulkan1 mesa-vulkan-drivers ca-certificates && rm -rf /var/lib/apt/lists/*
COPY --from=probe /build/netix-vulkan-device-probe /usr/local/bin/netix-vulkan-device-probe
WORKDIR /opt/netix
COPY pyproject.toml uv.lock README.md LICENSE NOTICE ./
COPY netix_compute_runtime ./netix_compute_runtime
COPY runtime/host_manager ./runtime/host_manager
RUN --mount=from=ghcr.io/astral-sh/uv:0.12.19@sha256:04d046b13e60d6bcec73cbc5e1cad25d680dea90c8573340950a0ac2d1aef424,source=/uv,target=/usr/local/bin/uv \
    uv build --wheel --out-dir /opt/netix/dist . \
 && UV_PROJECT_ENVIRONMENT=/usr/local UV_PYTHON_DOWNLOADS=never \
    uv sync --python /usr/local/bin/python --locked --no-dev --no-editable --inexact --no-cache \
 && rm -rf netix_compute_runtime runtime
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
USER 1000:1000
ENTRYPOINT ["netix-runtime-supervisor"]
CMD ["--help"]
