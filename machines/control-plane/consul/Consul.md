### Install Consul on us-east control plane servers

```
NODES=("us-east-server-1" "us-east-server-2" "us-east-server-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < consul-east.sh
done
```

### Install Consul on us-west control plane servers
```
NODES=("us-west-server-1" "us-west-server-2" "us-west-server-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < consul-west.sh
done
```
