# Tests

**Docker must already be installed**: [install it](https://docs.docker.com/engine/install/ubuntu/), then allow its [use without `sudo`](https://docs.docker.com/engine/install/linux-postinstall/). An NVIDIA graphics card is not needed.

`tests/run` tries everything in Docker on Ubuntu 22.04, 24.04 and 26.04, without touching your computer. For one version only: `tests/run 26.04`.

`tests/names` checks that every application of the list exists in at least one of these versions.

Pictures of the windows and logs are saved in `tests/output`, which is not part of the repository.
