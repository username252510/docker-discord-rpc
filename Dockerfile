FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      wget ca-certificates xvfb x11vnc fluxbox dbus-x11 python3-pip \
    && wget -O /tmp/discord.deb "https://discord.com/api/download?platform=linux&format=deb" \
    && apt-get install -y /tmp/discord.deb \
    && pip install --break-system-packages pypresence \
    && rm -rf /var/lib/apt/lists/* /tmp/discord.deb
COPY entrypoint.sh rpc.py /app/
RUN chmod +x /app/entrypoint.sh
ENTRYPOINT ["/app/entrypoint.sh"]
