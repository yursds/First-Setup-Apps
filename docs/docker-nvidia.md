# Docker with an NVIDIA graphics card

Follow the official guides in this order:

1. [Install Docker](https://docs.docker.com/engine/install/ubuntu/)
2. [Use Docker without `sudo`](https://docs.docker.com/engine/install/linux-postinstall/)
3. [Install the NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html), then connect it to Docker and check that the graphics card is visible:

   ```bash
   sudo nvidia-ctk runtime configure --runtime=docker
   sudo systemctl restart docker
   docker run --rm --gpus all ubuntu nvidia-smi
   ```
