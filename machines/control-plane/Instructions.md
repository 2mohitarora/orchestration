### Create Virtual Machines to host server components

```
NODES=("us-east-server-1" "us-east-server-2" "us-east-server-3" "us-west-server-1" "us-west-server-2" "us-west-server-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb create --cpus 1 --memory 1G debian "$n"
done
```

### Basic Updates on Machines and install docker

```
NODES=("us-east-server-1" "us-east-server-2" "us-east-server-3" "us-west-server-1" "us-west-server-2" "us-west-server-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < docker.sh
done
```

### Test

```
NODES=("us-east-server-1" "us-east-server-2" "us-east-server-3" "us-west-server-1" "us-west-server-2" "us-west-server-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -c 'sudo docker run hello-world' 
done
```

### Install Consul and set it up

Navigate to consul directory

### Install Nomad and set it up

Navigate to Nomad directory

### Destroy conrtol-plane
orb delete -f us-east-server-1
orb delete -f us-east-server-2
orb delete -f us-east-server-3
orb delete -f us-west-server-1
orb delete -f us-west-server-2
orb delete -f us-west-server-3
