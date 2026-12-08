#!/usr/bin/env bash

set -euo pipefail

CONF_DIR=/etc/consul.d
DATA_DIR=/opt/consul
KEYRING=/usr/share/keyrings/hashicorp-archive-keyring.gpg

log()  { printf '\n==> %s\n' "$*"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- checks
[ "$(id -u)" -eq 0 ] || die "run as root (e.g. orb -m <machine> -u root ...)"
[ -r /etc/debian_version ] || die "this script is for Debian"

NODE_NAME=$(hostname -s)

log "Installing prerequisites on $NODE_NAME"
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq
sudo apt-get install -y -qq curl gpg ca-certificates lsb-release iproute2 >/dev/null

CODENAME=bookworm

log "Adding the HashiCorp apt repository ($CODENAME)"
sudo curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor --yes -o "$KEYRING"
sudo echo "deb [signed-by=$KEYRING] https://apt.releases.hashicorp.com $CODENAME main" \
  > /etc/apt/sources.list.d/hashicorp.list
if ! sudo apt-get update -qq; then
  die "HashiCorp has no repo for '$CODENAME' yet. Re-run with --codename bookworm"
fi

log "Installing Consul"
sudo apt-get install -y -qq "consul${CONSUL_VERSION:+=$CONSUL_VERSION}" >/dev/null

CONSUL_VERSION_OUT=$(consul version)
printf '%s\n' "${CONSUL_VERSION_OUT%%$'\n'*}"

# ---------------------------------------------------------------- configure
log "Writing configuration to $CONF_DIR"
sudo install -d -m 750 "$CONF_DIR" "$CONF_DIR/tls" "$DATA_DIR"
sudo install -m 644 ./consul-config/consul-agent-ca.pem "$CONF_DIR/tls/ca.pem"

# The package ships a sample consul.hcl; replace it with ours.
sudo cat > "$CONF_DIR/consul.hcl" <<EOF
datacenter = "us-west"
primary_datacenter = "us-east"
server     = false
log_level  = "INFO"
data_dir = "$DATA_DIR"

ports {
  grpc = 8502
  grpc_tls = 8503
}

bind_addr      = "0.0.0.0"
advertise_addr = "{{ GetInterfaceIP \"eth0\" }}"
client_addr    = "0.0.0.0"

retry_join = ["us-west-consul-server-1.orb.local", "us-west-consul-server-2.orb.local", "us-west-consul-server-3.orb.local"]

addresses {
  http = "127.0.0.1"
}

tls {
  defaults {
    ca_file         = "/etc/consul.d/tls/ca.pem"
    verify_incoming = false
    verify_outgoing = true
  }
  internal_rpc {
    verify_server_hostname = true
  }
}

# Ask the servers for a certificate instead of shipping one.
auto_encrypt {
  tls = true
}
encrypt = "dF/vBysiufobkNRGAmkV/W5bDMTlcDvfvRQ9mq5J4lo="
EOF

sudo chown -R consul:consul "$CONF_DIR" "$DATA_DIR"
sudo chmod 640 "$CONF_DIR/consul.hcl"

log "Validating configuration"
sudo consul validate "$CONF_DIR"

# ---------------------------------------------------------------- start
log "Starting the consul service"
sudo systemctl daemon-reload
sudo systemctl enable consul >/dev/null 2>&1
sudo systemctl restart consul

log "Waiting for the agent to join (up to 60 s)"
export CONSUL_HTTP_ADDR=http://127.0.0.1:8500
for _ in $(seq 1 30); do
  if sudo consul members 2>/dev/null | sudo grep -qE "^$NODE_NAME[[:space:]].*alive"; then
    sudo consul members
    printf '\nDone: %s joined as a client.\n' "$NODE_NAME"
    exit 0
  fi
  sleep 2
done

printf '\nThe agent did not join in time. Recent log:\n' >&2
sudo journalctl -u consul --no-pager -n 30 >&2 || true
exit 1
