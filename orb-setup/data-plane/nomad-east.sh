#!/usr/bin/env bash
set -euo pipefail

CONSUL_ADDR="${CONSUL_ADDR:-127.0.0.1:8500}"
NOMAD_VERSION="${NOMAD_VERSION:-}"
CODENAME="${CODENAME:-bookworm}"
INTERFACE="${INTERFACE:-eth0}"


CONF_DIR=/etc/nomad.d
DATA_DIR=/opt/nomad/data
KEYRING=/usr/share/keyrings/hashicorp-archive-keyring.gpg

log()  { printf '\n==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- checks
[ "$(id -u)" -eq 0 ] || die "run as root (e.g. orb -m <machine> -u root ...)"
[ -r /etc/debian_version ] || die "this script is for Debian"

# ---------------------------------------------------------------- install
log "Installing prerequisites"
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq
sudo apt-get install -y -qq curl gpg ca-certificates lsb-release iproute2 >/dev/null

[ -n "$CODENAME" ] || CODENAME="$(lsb_release -cs)"

log "Adding the HashiCorp apt repository ($CODENAME)"
sudo curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor --yes -o "$KEYRING"
sudo echo "deb [signed-by=$KEYRING] https://apt.releases.hashicorp.com $CODENAME main" \
  > /etc/apt/sources.list.d/hashicorp.list
if ! sudo apt-get update -qq; then
  die "HashiCorp has no repo for '$CODENAME' yet. Re-run with --codename bookworm"
fi

log "Installing Nomad${NOMAD_VERSION:+ $NOMAD_VERSION}"
sudo apt-get install -y -qq "nomad${NOMAD_VERSION:+=$NOMAD_VERSION}" >/dev/null
NOMADL_VERSION_OUT=$(nomad version)
printf '%s\n' "${NOMADL_VERSION_OUT%%$'\n'*}"

# ---------------------------------------------------------------- configure
log "Writing configuration to $CONF_DIR"
sudo install -d -m 750 "$CONF_DIR"
sudo install -d -m 700 "$DATA_DIR"

ADDR="{{ GetInterfaceIP \\\"$INTERFACE\\\" }}"

# The package ships a sample nomad.hcl; replace it with ours.
sudo cat > "$CONF_DIR/nomad.hcl" <<EOF
datacenter = "dc1"
region     = "us-east"
data_dir   = "$DATA_DIR"
log_level  = "INFO"

bind_addr = "0.0.0.0"
advertise {
  http = "$ADDR"
  rpc  = "$ADDR"
  serf = "$ADDR"
}

client {
  enabled = true
  options {
    "driver.raw_exec.enable"    = "1"
    "docker.privileged.enabled" = "true"
  }
  # Docker adds docker0; task ports must be registered on the machine's real address.
  network_interface = "$INTERFACE"
  server_join {
    retry_join     = [ "us-east-nomad-server-1.orb.local", "us-east-nomad-server-2.orb.local", "us-east-nomad-server-3.orb.local" ]
    retry_max      = 3
    retry_interval = "15s"
  }
}

# Find the servers, and register tasks as services, through the local Consul agent.
consul {
  address          = "$CONSUL_ADDR"
  client_auto_join = true
}

plugin "docker" {
  config {
    volumes {
      enabled = true
    }
  }
}
EOF

sudo chmod 640 "$CONF_DIR/nomad.hcl"

# Clients must run as root (they mount task directories and manage cgroups).
SVC_USER="$(sudo systemctl show -p User --value nomad 2>/dev/null || true)"
if [ -n "$SVC_USER" ] && [ "$SVC_USER" != root ]; then
  warn "the nomad service runs as '$SVC_USER'; a client needs root. Edit the unit's User= line."
fi
sudo chown -R root:root "$CONF_DIR" "$DATA_DIR"

log "Validating configuration"
sudo nomad config validate "$CONF_DIR"

# ---------------------------------------------------------------- bridge
log "Starting to setup bridge mode"

CNI_VERSION="v1.10.0"
CNI_PATH="/opt/cni/bin"
TMPDIR_WORK="$(mktemp -d)"
ARCH="arm64"

base="https://github.com/containernetworking/plugins/releases/download/${CNI_VERSION}"
tgz="cni-plugins-linux-${ARCH}-${CNI_VERSION}.tgz"

sudo curl -fsSL --retry 3 -o "${TMPDIR_WORK}/${tgz}"        "${base}/${tgz}"        || die "Download failed: ${base}/${tgz}"
sudo curl -fsSL --retry 3 -o "${TMPDIR_WORK}/${tgz}.sha256" "${base}/${tgz}.sha256" || die "Checksum download failed"

( cd "$TMPDIR_WORK" && sha256sum -c --status "${tgz}.sha256" ) \
|| die "SHA-256 mismatch for ${tgz} — refusing to install."
log "Checksum verified"

sudo mkdir -p "$CNI_PATH"
sudo tar -C "$CNI_PATH" -xzf "${TMPDIR_WORK}/${tgz}" --no-same-owner
sudo chown -R root:root "$CNI_PATH"
sudo chmod 0755 "$CNI_PATH"

echo 1 | sudo tee /proc/sys/net/bridge/bridge-nf-call-arptables && \
  echo 1 | sudo tee /proc/sys/net/bridge/bridge-nf-call-ip6tables && \
  echo 1 | sudo tee /proc/sys/net/bridge/bridge-nf-call-iptables

# Write the sysctl file (overwrites it, so re-running is safe)
sudo tee /etc/sysctl.d/bridge.conf >/dev/null <<'EOF'
net.bridge.bridge-nf-call-arptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.bridge.bridge-nf-call-iptables = 1
EOF

# Apply now, without a reboot
sudo sysctl -p /etc/sysctl.d/bridge.conf
# ---------------------------------------------------------------- start
log "Starting the nomad service"
sudo systemctl daemon-reload
sudo systemctl enable nomad >/dev/null 2>&1
sudo systemctl restart nomad

export NOMAD_ADDR=http://127.0.0.1:4646

log "Waiting for the client to register with a server (up to 90 s)"
for _ in $(seq 1 45); do
  if sudo nomad node status -self 2>/dev/null | grep -qE '^Status[[:space:]]*=[[:space:]]*ready'; then
    sudo nomad node status -self | head -12
    printf '\nDone: Nomad client is ready.\n'
    exit 0
  fi
  sleep 2
done

printf '\nThe client did not become ready in time. Recent log:\n' >&2
sudo journalctl -u nomad --no-pager -n 30 >&2 || true
exit 1
