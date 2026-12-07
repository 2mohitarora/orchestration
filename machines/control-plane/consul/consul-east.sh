#!/usr/bin/env bash
set -euo pipefail
sudo docker pull hashicorp/consul:latest
sudo docker run --rm hashicorp/consul:latest version

sudo docker run -d \
  --restart unless-stopped \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v "$PWD/config/us-east-server.hcl:/etc/consul.d/server.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  -v "$PWD/certs/us-east-server-consul-0.pem:/consul/tls/server.pem:ro" \
  -v "$PWD/certs/us-east-server-consul-0-key.pem:/consul/tls/server-key.pem:ro" \
  hashicorp/consul:latest agent -config-dir=/etc/consul.d
