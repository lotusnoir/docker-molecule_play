"""Make the Docker driver of Molecule use the download cache of the CI runners.

The runners give the address of the cache (CI_CACHE_PROXY) and its certificate (/etc/ci-cache/ca.crt).
Without them, or when the cache does not answer, the tests download directly.
"""
import importlib.util
import pathlib
import subprocess
import sys

VARS = '''\
    ci_cache_proxy: >-
      {{ lookup('pipe', 'if [ -n "$CI_CACHE_PROXY" ] && [ -s /etc/ci-cache/ca.crt ] &&
      curl --silent --noproxy "*" --max-time 3 --output /dev/null "$CI_CACHE_PROXY"; then echo "$CI_CACHE_PROXY"; fi') }}
    ci_cache_no_proxy: "localhost,127.0.0.1,::1,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,{{ lookup('env', 'CI_SERVER_HOST') }}"
    ci_cache_env: >-
      {{ {} if not ci_cache_proxy else
         {"http_proxy": ci_cache_proxy, "https_proxy": ci_cache_proxy, "no_proxy": ci_cache_no_proxy,
          "HTTP_PROXY": ci_cache_proxy, "HTTPS_PROXY": ci_cache_proxy, "NO_PROXY": ci_cache_no_proxy} }}
'''
TASK = r'''
    # sudo ("become") removes the proxy variables by default
    - name: Trust the download cache of the CI
      ansible.builtin.shell: |
        set -e
        docker cp -q /etc/ci-cache/ca.crt {{ item.name | quote }}:/ci-cache.crt
        docker exec -i {{ item.name | quote }} sh -e <<'EOT'
        if command -v update-ca-certificates > /dev/null; then
          mv /ci-cache.crt /usr/local/share/ca-certificates/ci-cache.crt
          # Not in /tmp: systemd empties it while the instance starts
          TMPDIR=/var/cache update-ca-certificates > /dev/null
        elif command -v update-ca-trust > /dev/null; then
          mv /ci-cache.crt /etc/pki/ca-trust/source/anchors/ci-cache.crt
          update-ca-trust
        fi
        if [ -d /etc/sudoers.d ]; then
          echo 'Defaults env_keep += "http_proxy https_proxy no_proxy HTTP_PROXY HTTPS_PROXY NO_PROXY"' > /etc/sudoers.d/00-ci-cache
          chmod 440 /etc/sudoers.d/00-ci-cache
        fi
        EOT
      loop: "{{ molecule_yml.platforms }}"
      loop_control:
        label: "{{ item.name }}"
      when: ci_cache_proxy | length > 0
      changed_when: false
'''
OLD_ENV = 'env: "{{ item.env | default(omit) }}"'
NEW_ENV = 'env: "{{ ci_cache_env | combine(item.env | default({})) }}"'
LABELS = "    molecule_labels:\n"


def driver_folder():
    """The driver is molecule_plugins.docker, or molecule_docker in older versions."""
    for name in ("molecule_plugins", "molecule_docker"):
        spec = importlib.util.find_spec(name)
        if spec:
            root = pathlib.Path(spec.submodule_search_locations[0])
            return root / "docker" if name == "molecule_plugins" else root
    sys.exit("Docker driver of Molecule not found")


create = driver_folder() / "playbooks" / "create.yml"
text = create.read_text()
for expected in (LABELS, OLD_ENV):
    if text.count(expected) != 1:
        sys.exit(f"{create}: expected exactly one {expected!r}")
text = text.replace(LABELS, VARS + LABELS).replace(OLD_ENV, NEW_ENV)
create.write_text(text.rstrip("\n") + "\n" + TASK)
subprocess.check_call(["ansible-playbook", "--syntax-check", str(create)])
