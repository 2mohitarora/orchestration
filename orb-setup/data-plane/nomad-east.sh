#!/usr/bin/env bash
# Install Consul from HashiCorp's apt repository on Debian and run it as a client agent
# under systemd, joined to an existing cluster with gossip encryption and TLS (auto_encrypt).
#
# Usage (as root):
#   consul.sh --gossip-key KEY --ca-file /path/ca.pem [options]
#
# Options:
#   --gossip-key KEY      Cluster gossip key (or env GOSSIP_KEY). Required.
#   --ca-file PATH        Cluster CA certificate, PEM (or env CA_FILE). Required.
#   --join HOSTS          Comma-separated server addresses
#                         (default: consul-server-1.orb.local,consul-server-2.orb.local,consul-server-3.orb.local)
#   --datacenter NAME     Must match the servers (default: dc1)
#   --node NAME           Node name (default: this machine's short hostname)
#   --interface IFACE     Interface whose IP is advertised (default: eth0)
#   --version VERSION     Pin a package version, e.g. 1.22.2-1 (default: latest)
#   --codename NAME       Debian codename for the HashiCorp repo (default: this machine's)
#
# Safe to re-run: it rewrites the config and restarts the agent; data in /opt/consul is kept.

set -euo pipefail

GOSSIP_KEY="${GOSSIP_KEY:-}"
CA_FILE="${CA_FILE:-}"
JOIN="${JOIN:-consul-server-1.orb.local,consul-server-2.orb.local,consul-server-3.orb.local}"
DATACENTER="${DATACENTER:-dc1}"
NODE_NAME="${NODE_NAME:-$(hostname -s)}"
INTERFACE="${INTERFACE:-eth0}"
CONSUL_VERSION="${CONSUL_VERSION:-}"
CODENAME="${CODENAME:-}"

CONF_DIR=/etc/consul.d
DATA_DIR=/opt/consul
KEYRING=/usr/share/keyrings/hashicorp-archive-keyring.gpg

log()  { printf '\n==> %s\n' "$*"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [ $# -gt 0 ]; do
  case "$1" in
    --gossip-key) GOSSIP_KEY="$2"; shift 2 ;;
    --ca-file)    CA_FILE="$2"; shift 2 ;;
    --join)       JOIN="$2"; shift 2 ;;
    --datacenter) DATACENTER="$2"; shift 2 ;;
    --node)       NODE_NAME="$2"; shift 2 ;;
    --interface)  INTERFACE="$2"; shift 2 ;;
    --version)    CONSUL_VERSION="$2"; shift 2 ;;
    --codename)   CODENAME="$2"; shift 2 ;;
    -h|--help)    usage 0 ;;
    *)            printf 'Unknown option: %s\n\n' "$1" >&2; usage 1 ;;
  esac
done

# ---------------------------------------------------------------- checks
[ "$(id -u)" -eq 0 ] || die "run as root (e.g. orb -m <machine> -u root ...)"
[ -r /etc/debian_version ] || die "this script is for Debian"
[ -n "$GOSSIP_KEY" ] || die "--gossip-key is required"
[ -n "$CA_FILE" ] || die "--ca-file is required"
[ -r "$CA_FILE" ] || die "cannot read CA file: $CA_FILE"
grep -q 'BEGIN CERTIFICATE' "$CA_FILE" || die "$CA_FILE is not a PEM certificate"
ip -4 -o addr show "$INTERFACE" >/dev/null 2>&1 || die "interface $INTERFACE not found (see: ip -br addr)"

if ss -ltn 2>/dev/null | grep -qE ':(8301|8500)\b'; then
  if ! systemctl is-active --quiet consul 2>/dev/null; then
    die "ports 8301/8500 are already in use (another Consul agent, maybe in Docker?). Stop it first."
  fi
fi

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

log "Installing Consul${CONSUL_VERSION:+ $CONSUL_VERSION}"
sudo apt-get install -y -qq "consul${CONSUL_VERSION:+=$CONSUL_VERSION}" >/dev/null
sudo consul version | head -1

# ---------------------------------------------------------------- configure
log "Writing configuration to $CONF_DIR"
install -d -m 750 "$CONF_DIR" "$CONF_DIR/tls" "$DATA_DIR"
install -m 644 "$CA_FILE" "$CONF_DIR/tls/ca.pem"

# Turn "a,b,c" into "a", "b", "c" for HCL.
JOIN_HCL="$(printf '%s' "$JOIN" | sed 's/[[:space:]]//g; s/,/", "/g; s/^/"/; s/$/"/')"

# The package ships a sample consul.hcl; replace it with ours.
cat > "$CONF_DIR/consul.hcl" <<EOF
datacenter = "$DATACENTER"
node_name  = "$NODE_NAME"
data_dir   = "$DATA_DIR"
log_level  = "INFO"
server     = false

bind_addr      = "0.0.0.0"
advertise_addr = "{{ GetInterfaceIP \"$INTERFACE\" }}"
client_addr    = "127.0.0.1"

retry_join = [$JOIN_HCL]

encrypt = "$GOSSIP_KEY"

tls {
  defaults {
    ca_file         = "$CONF_DIR/tls/ca.pem"
    verify_incoming = false
    verify_outgoing = true
  }
  internal_rpc {
    verify_server_hostname = true
  }
}

# Get this agent's TLS certificate from the servers.
auto_encrypt {
  tls = true
}
EOF

chown -R consul:consul "$CONF_DIR" "$DATA_DIR"
chmod 640 "$CONF_DIR/consul.hcl"

log "Validating configuration"
consul validate "$CONF_DIR"

# ---------------------------------------------------------------- start
log "Starting the consul service"
systemctl daemon-reload
systemctl enable consul >/dev/null 2>&1
systemctl restart consul

log "Waiting for the agent to join (up to 60 s)"
export CONSUL_HTTP_ADDR=http://127.0.0.1:8500
for _ in $(seq 1 30); do
  if consul members 2>/dev/null | grep -qE "^$NODE_NAME[[:space:]].*alive"; then
    consul members
    printf '\nDone: %s joined datacenter %s as a client.\n' "$NODE_NAME" "$DATACENTER"
    exit 0
  fi
  sleep 2
done

printf '\nThe agent did not join in time. Recent log:\n' >&2
journalctl -u consul --no-pager -n 30 >&2 || true
exit 1
