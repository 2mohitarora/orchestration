datacenter = "dc1"
region     = "us-west"
data_dir   = "/opt/nomad/data"
log_level  = "INFO"

# The node's address on consul-net (the holder container's eth0).
bind_addr = "0.0.0.0"

server {
  enabled          = true
  bootstrap_expect = 3

  # Fallback only: servers normally find each other through Consul (below).
  server_join {
    retry_join = ["us-west-nomad-server-1", "us-west-nomad-server-2", "us-west-nomad-server-3"]
  }
}

# The Consul client agent in the same network namespace. This will be local in production setup
consul {
  address          = "us-west-consul-server-1:8500"
  server_auto_join = true
  client_auto_join = true
}

ui {
  enabled = true
}
