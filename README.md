# Molecule runner: ansible-core 2.18.13

Image used by the CI to run the Molecule tests of the Ansible roles.
It holds ansible-core, Molecule with its Docker driver, the linters and the Ansible collections.

## Available versions

| Image tag | ansible-core | Python | Use |
| --- | --- | --- | --- |
| `2.15.13` | 2.15.13 | 3.9 | Old targets: EL8, Ubuntu 18 and 20, Debian 9 and 10 |
| `2.18.13` | 2.18.13 | 3.11 | Previous main version |
| `2.22.1`, `latest` | 2.22.1 | 3.13 | Default version |

## Build

```shell
docker build -t lotusnoir/molecule_play:2.18.13 .
```

## Test a role

Run it from the directory of the role:

```shell
docker run --rm \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$PWD/..:/roles" -w "/roles/$(basename "$PWD")" \
  -e ANSIBLE_ROLES_PATH=/roles \
  lotusnoir/molecule_play:2.18.13 molecule test -s debian13
```

## Change a version

- `Dockerfile`: `ANSIBLE_VERSION`, and the Python version of the base image
- `.gitlab-ci.yml`: `ANSIBLE_VERSION`, used as image tag
- `requirements.txt`: Molecule and the linters
- `requirements.yml`: Ansible collections
