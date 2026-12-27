#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Installs the pinned GitHub CLI for later steps of the same workflow job.
set -euo pipefail

CLI_DIR=$(mktemp -d "$RUNNER_TEMP/netix-gh.XXXXXX")
# The host's own gh build: the build-only pool has x86_64 and aarch64 runners.
case "$(uname -m)" in
  x86_64) GH_ARCH=amd64 GH_SHA=e4d4bb4498e8d007abe545b6568926793ace1b6447da598294a610018cb164be ;;
  aarch64) GH_ARCH=arm64 GH_SHA=ea4e7a581a32ccad6cc7923cb1576ac5859ba4b9a16ab22eb8f8a96e78e2e961 ;;
  *) echo "no pinned gh build for $(uname -m)" >&2; exit 1 ;;
esac
curl --fail --silent --show-error --location \
  https://github.com/cli/cli/releases/download/v2.100.0/gh_2.100.0_linux_${GH_ARCH}.tar.gz \
  -o "$CLI_DIR/gh.tar.gz"
echo "${GH_SHA}  $CLI_DIR/gh.tar.gz" | sha256sum --check --strict
tar -xzf "$CLI_DIR/gh.tar.gz" -C "$CLI_DIR"
echo "$CLI_DIR/gh_2.100.0_linux_${GH_ARCH}/bin" >> "$GITHUB_PATH"
