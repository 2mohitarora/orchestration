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
