### Initial export
```
export CONSUL_IMAGE=hashicorp/consul:latest
```

### Initial Test
```
docker pull "$CONSUL_IMAGE"
docker run --rm "$CONSUL_IMAGE" version
```

### Create separate networks to simulate production environment
```
docker network create us-east-net
docker network create us-west-net
```

### Generate the gossip encryption key (No need to do this)
```
GOSSIP_KEY=$(docker run --rm "$CONSUL_IMAGE" keygen)
echo "$GOSSIP_KEY"
cat > config/gossip.hcl <<EOF
encrypt = "$GOSSIP_KEY"
EOF
```

### Create the certificate authority (No need to do this)
```
docker run --rm -v "$PWD/certs:/certs" -w /certs "$CONSUL_IMAGE" \
  tls ca create -domain=consul
```

### Create certificate for each server (No need to do this)
```
  docker run --rm -v "$PWD/certs:/certs" -w /certs "$CONSUL_IMAGE" \
    tls cert create -server -dc="us-east" -domain=consul \
    -additional-dnsname="*.us-east.consul" -additional-dnsname="*.us-west.consul" -additional-dnsname="*.server.us-east.consul" -additional-dnsname="*.server.us-west.consul"
  
  docker run --rm -v "$PWD/certs:/certs" -w /certs "$CONSUL_IMAGE" \
    tls cert create -server -dc="us-west" -domain=consul \
    -additional-dnsname="*.us-east.consul" -additional-dnsname="*.us-west.consul" -additional-dnsname="*.server.us-east.consul" -additional-dnsname="*.server.us-west.consul"  
```    

### Start 3 servers in East
```
docker run -d --name us-east-consul-server-1 --hostname us-east-consul-server-1 \
  --network us-east-net --restart unless-stopped \
  -p 127.0.0.1:8501:8501 \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v us-east-consul-server-1-data:/consul/data \
  -v "$PWD/config/us-east-server.hcl:/etc/consul.d/server.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  -v "$PWD/certs/us-east-server-consul-0.pem:/consul/tls/server.pem:ro" \
  -v "$PWD/certs/us-east-server-consul-0-key.pem:/consul/tls/server-key.pem:ro" \
  "$CONSUL_IMAGE" agent -node=us-east-consul-server-1 -config-dir=/etc/consul.d
```
  
```
docker run -d --name us-east-consul-server-2 --hostname us-east-consul-server-2 \
  --network us-east-net --restart unless-stopped \
  -p 127.0.0.1:8502:8501 \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v us-east-consul-server-2-data:/consul/data \
  -v "$PWD/config/us-east-server.hcl:/etc/consul.d/server.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  -v "$PWD/certs/us-east-server-consul-0.pem:/consul/tls/server.pem:ro" \
  -v "$PWD/certs/us-east-server-consul-0-key.pem:/consul/tls/server-key.pem:ro" \
  "$CONSUL_IMAGE" agent -node=us-east-consul-server-2 -config-dir=/etc/consul.d
```

```
docker run -d --name us-east-consul-server-3 --hostname us-east-consul-server-3 \
  --network us-east-net --restart unless-stopped \
  -p 127.0.0.1:8503:8501 \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v us-east-consul-server-3-data:/consul/data \
  -v "$PWD/config/us-east-server.hcl:/etc/consul.d/server.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  -v "$PWD/certs/us-east-server-consul-0.pem:/consul/tls/server.pem:ro" \
  -v "$PWD/certs/us-east-server-consul-0-key.pem:/consul/tls/server-key.pem:ro" \
  "$CONSUL_IMAGE" agent -node=us-east-consul-server-3 -config-dir=/etc/consul.d
```

# Wait for a leader
```
until docker exec us-east-consul-server-1 consul operator raft list-peers 2>/dev/null | grep -q leader; do
  echo "waiting for leader..."; sleep 2
done
docker exec us-east-consul-server-1 consul operator raft list-peers
```

# Start a client agent which will also act as a jumpbox later
```
docker run -d --name us-east-jumpbox --hostname us-east-jumpbox \
  --network us-east-net --restart unless-stopped \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v us-east-jumpbox-data:/consul/data \
  -v "$PWD/config/us-east-client.hcl:/etc/consul.d/client.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  "$CONSUL_IMAGE" agent -node=us-east-jumpbox -config-dir=/etc/consul.d
```

# Verify and check UI
```
docker exec us-east-jumpbox consul members
https://127.0.0.1:8501/
```

### Start 3 servers in West
```
docker run -d --name us-west-consul-server-1 --hostname us-west-consul-server-1 \
  --network us-west-net --restart unless-stopped \
  -p 127.0.0.1:8504:8501 \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v us-west-consul-server-1-data:/consul/data \
  -v "$PWD/config/us-west-server.hcl:/etc/consul.d/server.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  -v "$PWD/certs/us-west-server-consul-0.pem:/consul/tls/server.pem:ro" \
  -v "$PWD/certs/us-west-server-consul-0-key.pem:/consul/tls/server-key.pem:ro" \
  "$CONSUL_IMAGE" agent -node=us-west-consul-server-1 -config-dir=/etc/consul.d
```
  
```
docker run -d --name us-west-consul-server-2 --hostname us-west-consul-server-2 \
  --network us-west-net --restart unless-stopped \
  -p 127.0.0.1:8505:8501 \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v us-west-consul-server-2-data:/consul/data \
  -v "$PWD/config/us-west-server.hcl:/etc/consul.d/server.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  -v "$PWD/certs/us-west-server-consul-0.pem:/consul/tls/server.pem:ro" \
  -v "$PWD/certs/us-west-server-consul-0-key.pem:/consul/tls/server-key.pem:ro" \
  "$CONSUL_IMAGE" agent -node=us-west-consul-server-2 -config-dir=/etc/consul.d
```

```
docker run -d --name us-west-consul-server-3 --hostname us-west-consul-server-3 \
  --network us-west-net --restart unless-stopped \
  -p 127.0.0.1:8506:8501 \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v us-west-consul-server-3-data:/consul/data \
  -v "$PWD/config/us-west-server.hcl:/etc/consul.d/server.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  -v "$PWD/certs/us-west-server-consul-0.pem:/consul/tls/server.pem:ro" \
  -v "$PWD/certs/us-west-server-consul-0-key.pem:/consul/tls/server-key.pem:ro" \
  "$CONSUL_IMAGE" agent -node=us-west-consul-server-3 -config-dir=/etc/consul.d
```

### Wait for a leader
```
until docker exec us-west-consul-server-1 consul operator raft list-peers 2>/dev/null | grep -q leader; do
  echo "waiting for leader..."; sleep 2
done
docker exec us-west-consul-server-1 consul operator raft list-peers
```

### Verify
```
https://127.0.0.1:8504/
```

### Join clusters
```
docker exec us-east-consul-server-1 consul members -wan
docker exec us-west-consul-server-1 consul members -wan
docker exec us-west-consul-server-1 consul join -wan us-east-consul-server-1.orb.local 
```


### Start a client agent which will also act as a jumpbox later (This will not work until clusters are joined)
```
docker run -d --name us-west-jumpbox --hostname us-west-jumpbox \
  --network us-west-net --restart unless-stopped \
  -e CONSUL_HTTP_ADDR=http://127.0.0.1:8500 \
  -v us-west-jumpbox-data:/consul/data \
  -v "$PWD/config/us-west-client.hcl:/etc/consul.d/client.hcl:ro" \
  -v "$PWD/config/gossip.hcl:/etc/consul.d/gossip.hcl:ro" \
  -v "$PWD/certs/consul-agent-ca.pem:/consul/tls/ca.pem:ro" \
  "$CONSUL_IMAGE" agent -node=us-west-jumpbox -config-dir=/etc/consul.d
```

### Verify and check UI
```
docker exec us-west-jumpbox consul members
https://127.0.0.1:8504/
```
