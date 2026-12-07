### Create Virtual Machines to host applications

```
NODES=("us-east-client-1" "us-east-client-2" "us-east-client-3" "us-west-client-1" "us-west-client-2" "us-west-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb create --cpus 1 --memory 1G debian "$n"
done
```

### Basic Updates on Machines and install docker

```
NODES=("us-east-client-1" "us-east-client-2" "us-east-client-3" "us-west-client-1" "us-west-client-2" "us-west-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < docker.sh
done
```

### Test

```
NODES=("us-east-client-1" "us-east-client-2" "us-east-client-3" "us-west-client-1" "us-west-client-2" "us-west-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -c 'sudo docker run hello-world' 
done
```
