job "sample" {
  type        = "service"
  group "sample" {
    count = 1

    network {
      port "http" {
        to = 5678
      }
    }

    service {
      name     = "sample"
      port     = "http"
      provider = "consul"

      check {
        type     = "http"
        path     = "/"
        interval = "10s"
        timeout  = "2s"
      }
    }

    task "echo" {
      driver = "docker"

      config {
        image = "hashicorp/http-echo:latest"
        args  = ["-listen=:5678", "-text=hello from ${node.unique.name}"]
        ports = ["http"]
      }

      resources {
        cpu    = 50   # MHz
        memory = 32   # MB
      }
    }
  }
}
