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
