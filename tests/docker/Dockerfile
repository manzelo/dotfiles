# Test environment: only what should be cached. The repo itself is
# mounted at runtime, not copied in here.
ARG BASE=ubuntu:24.04
FROM ${BASE}

# sudo and git are missing from the base images and needed by the installer
RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends sudo git ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# A non-root user: the only way to test the real path, in particular the
# chsh step which used to target root by mistake in an earlier version.
RUN useradd -m -s /bin/bash tester \
 && echo "tester ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/tester

USER tester
WORKDIR /home/tester
