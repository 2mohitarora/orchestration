### Create Virtual Machines to host applications

```
NODES=("us-east-client-1" "us-east-client-2" "us-east-client-3" "us-west-client-1" "us-west-client-2" "us-west-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb create --cpus 1 --memory 1G debian "$n"
done
```

### Basic updates on machines and install docker

```
NODES=("us-east-client-1" "us-east-client-2" "us-east-client-3" "us-west-client-1" "us-west-client-2" "us-west-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < docker.sh
done
```

### Test docker installation

```
NODES=("us-east-client-1" "us-east-client-2" "us-east-client-3" "us-west-client-1" "us-west-client-2" "us-west-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -c 'sudo docker run hello-world' 
done
```

### Install Consul Client Agent on East nodes

```
NODES=("us-east-client-1" "us-east-client-2" "us-east-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < consul-east.sh 
done
```

### Install Consul Client Agent on West nodes

```
NODES=("us-west-client-1" "us-west-client-2" "us-west-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < consul-west.sh
done
```
### Install Nomad Agent on East nodes

```
NODES=("us-east-client-1" "us-east-client-2" "us-east-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < nomad-east.sh 
done
```

### Install Nomad Agent on West nodes

```
NODES=("us-west-client-1" "us-west-client-2" "us-west-client-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < nomad-west.sh
done
```

### Test Scheduling

```
nomad job run -address=http://127.0.0.1:4646 -region=us-east sample.nomad.hcl
nomad job run -address=http://127.0.0.1:4650 -region=us-west sample.nomad.hcl
```
