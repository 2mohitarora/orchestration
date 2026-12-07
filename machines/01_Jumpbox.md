### Create Virtual Machines for jumpbox

```
NODES=("us-east-jumpbox" "us-west-jumpbox")

for n in "${NODES[@]}"; do
  echo "=== $n ==="
  orb create --cpus 1 --memory 1G debian "$n"
done
```
