datacenter = "us-east"
primary_datacenter = "us-east"
server     = false
log_level  = "INFO"

bind_addr      = "0.0.0.0"
advertise_addr = "{{ GetInterfaceIP \"eth0\" }}"
client_addr    = "0.0.0.0"

retry_join = ["us-east-consul-server-1.orb.local", "us-east-consul-server-2.orb.local", "us-east-consul-server-3.orb.local"]

addresses {
  http = "127.0.0.1"
}

tls {
  defaults {
    ca_file         = "/consul/tls/ca.pem"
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
