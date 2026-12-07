### Initial export
```
export NOMAD_IMAGE=hashicorp/nomad:latest
```

### Initial Test
```
docker pull "$NOMAD_IMAGE"
docker run --rm "$NOMAD_IMAGE" version
```
### Start 3 servers in East
```
docker run -d --name us-east-nomad-server-1 --hostname us-east-nomad-server-1 \
  --network us-east-net --restart unless-stopped \
  -p 127.0.0.1:4646:4646 \
  -e NOMAD_ADDR=http://127.0.0.1:4646 \
  -v us-east-nomad-server-1-data:/opt/nomad/data \
  -v "$PWD/config/us-east-server.hcl:/etc/nomad.d/server.hcl:ro" \
  "$NOMAD_IMAGE" agent -config=/etc/nomad.d
```

```
docker run -d --name us-east-nomad-server-2 --hostname us-east-nomad-server-2 \
  --network us-east-net --restart unless-stopped \
  -p 127.0.0.1:4647:4646 \
  -e NOMAD_ADDR=http://127.0.0.1:4646 \
  -v us-east-nomad-server-2-data:/opt/nomad/data \
  -v "$PWD/config/us-east-server.hcl:/etc/nomad.d/server.hcl:ro" \
  "$NOMAD_IMAGE" agent -config=/etc/nomad.d
```

```
docker run -d --name us-east-nomad-server-3 --hostname us-east-nomad-server-3 \
  --network us-east-net --restart unless-stopped \
  -p 127.0.0.1:4648:4646 \
  -e NOMAD_ADDR=http://127.0.0.1:4646 \
  -v us-east-nomad-server-3-data:/opt/nomad/data \
  -v "$PWD/config/us-east-server.hcl:/etc/nomad.d/server.hcl:ro" \
  "$NOMAD_IMAGE" agent -config=/etc/nomad.d
```

### Verify and check UI
```
docker exec us-east-nomad-server-1 nomad server members
https://127.0.0.1:4646/
```

### Start 3 servers in West
```
docker run -d --name us-west-nomad-server-1 --hostname us-west-nomad-server-1 \
  --network us-west-net --restart unless-stopped \
  -p 127.0.0.1:4649:4646 \
  -e NOMAD_ADDR=http://127.0.0.1:4646 \
  -v us-west-nomad-server-1-data:/opt/nomad/data \
  -v "$PWD/config/us-west-server.hcl:/etc/nomad.d/server.hcl:ro" \
  "$NOMAD_IMAGE" agent -config=/etc/nomad.d
```

```
docker run -d --name us-west-nomad-server-2 --hostname us-west-nomad-server-2 \
  --network us-west-net --restart unless-stopped \
  -p 127.0.0.1:4650:4646 \
  -e NOMAD_ADDR=http://127.0.0.1:4646 \
  -v us-west-nomad-server-2-data:/opt/nomad/data \
  -v "$PWD/config/us-west-server.hcl:/etc/nomad.d/server.hcl:ro" \
  "$NOMAD_IMAGE" agent -config=/etc/nomad.d
```

```
docker run -d --name us-west-nomad-server-3 --hostname us-west-nomad-server-3 \
  --network us-west-net --restart unless-stopped \
  -p 127.0.0.1:4651:4646 \
  -e NOMAD_ADDR=http://127.0.0.1:4646 \
  -v us-west-nomad-server-3-data:/opt/nomad/data \
  -v "$PWD/config/us-west-server.hcl:/etc/nomad.d/server.hcl:ro" \
  "$NOMAD_IMAGE" agent -config=/etc/nomad.d
```
### Verify and check UI
```
docker exec us-west-nomad-server-1 nomad server members
https://127.0.0.1:4650/
```

### Federate the regions
```
docker exec us-west-nomad-server-1 nomad server join us-east-nomad-server-1.orb.local
```

### Run a sample job
docker run --rm --network us-east-net "$NOMAD_IMAGE" job run -address=http://us-east-nomad-server-1:4646 -region=east redis.hcl
