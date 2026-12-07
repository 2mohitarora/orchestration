datacenter       = "us-east"
primary_datacenter = "us-east"
server           = true
bootstrap_expect = 3
log_level        = "INFO"

# Listen on all container interfaces, advertise the container's IP on consul-net.
bind_addr      = "0.0.0.0"
advertise_addr = "{{ GetInterfaceIP \"eth0\" }}"
client_addr    = "0.0.0.0"

# Container names resolve through Docker's DNS on consul-net.
retry_join = ["us-east-server-1.orb.local", "us-east-server-2.orb.local", "us-east-server-3.orb.local"]

ui_config {
  enabled = true
}

# Plaintext HTTP only on loopback inside the container (docker exec, healthchecks).
addresses {
  http = "127.0.0.1"
}

ports {
  http  = 8500
  https = 8501
}

performance {
  raft_multiplier = 1
}

tls {
  defaults {
    ca_file         = "/consul/tls/ca.pem"
    cert_file       = "/consul/tls/server.pem"
    key_file        = "/consul/tls/server-key.pem"
    verify_incoming = true
    verify_outgoing = true
  }
  internal_rpc {
    verify_server_hostname = true
  }
  # Browsers and curl don't need a client certificate on the HTTPS API.
  https {
    verify_incoming = false
  }
}

# Servers sign certificates for client agents.
auto_encrypt {
  allow_tls = true
}
