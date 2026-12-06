### Initial export
```
export NOMAD_IMAGE=hashicorp/nomad:latest
```

### Initial Test
```
docker pull "$CONSUL_IMAGE"
docker run --rm "$CONSUL_IMAGE" version
```
