### Install tools

```
brew install docker
```

### Install Orbstack

```
brew install --cask orbstack

# Change docker settings in Orbstack
{
  "features": {
    "containerd-snapshotter": true
  }
}

# Start Orbstack
```

### Install Nomad CLI

```
brew tap hashicorp/tap
brew install hashicorp/tap/nomad
```

### Tear Down
```
orb delete -f us-east-client-1
orb delete -f us-east-client-2
orb delete -f us-east-client-3
orb delete -f us-west-client-1
orb delete -f us-west-client-2
orb delete -f us-west-client-3

docker rm -f -v $(docker ps -aq) 
docker volume prune -a -f  
```
