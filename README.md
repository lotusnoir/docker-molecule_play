<!-- markdownlint-disable MD013 -->

# Docker Image to test molecule playbooks

This docker image contains molecule / docker and all necessary package to run molecule test.

- docker build -t test-build-moleculeplay .
- docker stop test-moleculeplay && docker rm test-moleculeplay
- docker run -d --name=test-moleculeplay --privileged --volume=/sys/fs/cgroup:/sys/fs/cgroup:ro test-build-moleculeplay
- docker exec test-moleculeplay systemctl --version
- docker exec test-moleculeplay goss --version
- docker stop test-moleculeplay && docker rm test-moleculeplay

### Matrix version

python:3.11-slim-trixie - ansible-core==2.18.11 > latest
python:3.10-slim-trixie - ansible-core==2.17.14
python:3.9-slim-trixie - ansible-core==2.15.13
