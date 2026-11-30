FROM node:24-bookworm-slim

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        python3 \
        python3-pip \
        git \
        ca-certificates \
        bash \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --shell /bin/bash zuul \
    && mkdir -p /workspace /home/zuul/.ansible/tmp \
    && chown -R zuul:zuul /workspace /home/zuul

WORKDIR /workspace

USER zuul

CMD ["/bin/sh", "-c", "sleep infinity"]
