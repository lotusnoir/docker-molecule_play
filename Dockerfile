FROM python:3.11-slim-trixie
LABEL maintainer="lotusnoir"

ENV container=docker
ENV PIP_ROOT_USER_ACTION=ignore

### repos
RUN apt-get update -y && apt-get install -y --no-install-recommends curl gpg && apt-get clean && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg \
    && echo \
     "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/debian \
     trixie stable" | tee /etc/apt/sources.list.d/docker.list

### apt requirements
RUN apt-get update -y \
    && apt-get install -y --no-install-recommends git apt-transport-https ca-certificates libssl-dev gnupg-agent lsb-release docker-ce docker-ce-cli containerd.io libssl-dev python3-setuptools python3-netaddr wget \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

### pip and curl pkgs
RUN /usr/local/bin/python -m pip install --no-cache --upgrade pip \
    && pip3 install --no-cache --disable-pip-version-check ansible-core==2.18.11 ansible-lint molecule molecule-docker jmespath flake8 yamllint passlib \
    && wget -q -O /usr/local/bin/goss https://github.com/aelsabbahy/goss/releases/download/v0.4.9/goss-linux-amd64 && chmod +x /usr/local/bin/goss 
RUN update-ca-certificates --fresh && export SSL_CERT_DIR=/etc/ssl/certs
RUN ansible-galaxy collection install ansible.netcommon ansible.posix ansible.utils ansible.windows codeaffen.phpipam community.docker community.general community.hashi_vault community.mysql community.vmware community.windows community.crypto community.libvirt confluent.platform crowdstrike.falcon devsec.hardening freeipa.ansible_freeipa grafana.grafana junipernetworks.junos prometheus.prometheus redpanda.cluster vmware.vmware fortinet.fortimanager gluster.gluster netbox.netbox community.postgresql

