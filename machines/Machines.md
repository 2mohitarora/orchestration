### Create East Virtual Machines to host server components

```
EAST_NODES=("us-east-server-1" "us-east-server-2" "us-east-server-3")

for n in "${EAST_NODES[@]}"; do
  orb create --cpus 1 --memory 1G debian "$n"
done
```

### Basic Updates on Machines and install docker

```
EAST_NODES=("us-east-server-1" "us-east-server-2" "us-east-server-3")

for n in "${EAST_NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < docker.sh
done
```

### Test

```
EAST_NODES=("us-east-server-1" "us-east-server-2" "us-east-server-3")

for n in "${EAST_NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < docker.sh
done
```
