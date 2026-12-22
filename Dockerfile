# Previous main runner: every playbook works with this ansible-core version
FROM python:3.11-slim-trixie
LABEL maintainer="lotusnoir"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_ROOT_USER_ACTION=ignore \
    SSL_CERT_DIR=/etc/ssl/certs

### System packages (Docker client only: the daemon is the one of the CI runner)
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && curl -fsSL https://download.docker.com/linux/debian/gpg -o /usr/share/keyrings/docker.asc \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable" \
        > /etc/apt/sources.list.d/docker.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends docker-ce-cli git openssh-client rsync wget \
    && rm -rf /var/lib/apt/lists/*

### Ansible, Molecule and linters
ARG ANSIBLE_VERSION=2.18.13
COPY requirements.txt requirements.yml /tmp/
RUN pip install "ansible-core==${ANSIBLE_VERSION}" -r /tmp/requirements.txt

### Ansible collections
RUN ansible-galaxy collection install -r /tmp/requirements.yml

### Molecule Docker driver: poll every second instead of 5 (3 waits per test), and leave no volume behind
# hadolint ignore=DL3003
RUN cd "$(python -c 'import molecule_docker as m; print(m.__path__[0])')/playbooks" \
    && sed -i 's/^\( *\)retries: 300$/\1retries: 1500\n\1delay: 1/' create.yml destroy.yml \
    && sed -i 's/keep_volumes | default(true)/keep_volumes | default(false)/' destroy.yml \
    && grep -q 'delay: 1$' create.yml && grep -q 'delay: 1$' destroy.yml && grep -q 'default(false)' destroy.yml
