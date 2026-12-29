# Third-party components

NETIX-owned source in this repository is Apache-2.0; LICENSE and NOTICE are included in distributions. No model code, model weights, training datasets, copied published-model configurations, OpenAI tokenizer assets, Ultralytics exporters, or internal hardware diagnostics are included.

The Python library has no runtime package dependencies. Packaging uses setuptools and wheel under their own licenses; they are build tools, not relicensed project code.

Development and CI tooling in `[dependency-groups].dev` (`uv.lock`, not bundled in the built wheel or container image) uses third-party tools and their transitive dependencies under their respective upstream licenses:

- `mypy` (MIT) and its transitive dependencies: `ast-serialize` (MIT), `librt` (MIT), `mypy-extensions` (MIT), `pathspec` (MPL-2.0), `typing-extensions` (PSF-2.0)
- `pytest` (MIT) and its transitive dependencies: `colorama` (BSD-3-Clause), `iniconfig` (MIT), `packaging` (Apache-2.0 OR BSD-2-Clause), `pluggy` (MIT), `pygments` (BSD-2-Clause)
- `ruff` (MIT)

The optional OCI base includes CPython, Debian packages, the Vulkan loader and Mesa drivers. Their upstream licenses and packaged copyright notices remain applicable and are retained in the image. The image as a collection is not represented as entirely Apache-2.0. The device probe is NETIX implementation code using the Vulkan public API; SDK headers and linked libraries retain upstream terms.

Client plugins and model artifacts have separate licenses. This project grants no rights to Qwen model materials or Ultralytics packages. Clients must select and distribute their own dependencies and data under appropriate terms.
