### Install Consul on us-east control plane servers

```
NODES=("us-east-server-1" "us-east-server-2" "us-east-server-3")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb -m "$n" -u root bash -s < consul.sh
done
```

### Install Consul on us-west control plane servers
