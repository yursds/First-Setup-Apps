ARG V=26.04
FROM ubuntu:${V}
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends zenity xvfb xdotool imagemagick sudo dconf-cli wget ca-certificates python3 libglib2.0-bin dbus dbus-x11 adwaita-icon-theme fonts-dejavu-core fonts-ubuntu x11-utils openbox apt-utils
# Same user id as the host, so that the output files belong to you.
# Recent images already have a user called ubuntu with id 1000.
ARG USER_ID=1000
RUN (userdel -r ubuntu 2> /dev/null || true) && useradd -m -u ${USER_ID} -s /bin/bash tester && echo 'tester ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/tester
USER tester
WORKDIR /home/tester
