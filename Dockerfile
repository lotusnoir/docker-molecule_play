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

### Molecule Docker driver: create and delete the instances directly, without async jobs to poll (about 15 seconds per test),
### skip the search of a Dockerfile for the ready to use images, and leave no volume behind
# hadolint ignore=DL3003
RUN cd "$(python -c 'import molecule_docker as m; print(m.__path__[0])')/playbooks" \
    && sed -i -e '/^ *async: 7200$/d' -e '/^ *poll: 0$/d' -e '/- name: Wait for instance(s)/,/^$/d' create.yml destroy.yml \
    && sed -i 's/^\( *\)register: dockerfile_stats$/&\n\1when: not item.pre_build_image | default(false)/' create.yml \
    && sed -i 's/keep_volumes | default(true)/keep_volumes | default(false)/' destroy.yml \
    && ! grep -Eq 'async_status|async: |poll: ' create.yml destroy.yml \
    && grep -A1 'register: dockerfile_stats' create.yml | grep -q 'when: ' \
    && grep -q 'keep_volumes | default(false)' destroy.yml

### Molecule Docker driver: use the download cache of the CI runners, when there is one
COPY add_ci_cache.py /tmp/
RUN python /tmp/add_ci_cache.py
