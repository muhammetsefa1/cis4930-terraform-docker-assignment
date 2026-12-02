terraform {
  required_version = ">= 1.14.0, < 2.0.0"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.6.2"
    }
  }
}

provider "docker" {}

resource "docker_network" "validation" {
  name = "cis4930-iac-validation"
}

resource "docker_image" "nginx" {
  name         = "nginx:1.28.0-alpine"
  keep_locally = true
}

resource "docker_image" "alpine" {
  name         = "alpine:3.22"
  keep_locally = true
}

resource "docker_container" "web" {
  name  = "web"
  image = docker_image.nginx.image_id
  networks_advanced {
    name = docker_network.validation.name
  }
  ports {
    internal = 80
    external = 8081
    ip       = "127.0.0.1"
  }
  volumes {
    host_path      = abspath("${path.module}/site/index.html")
    container_path = "/usr/share/nginx/html/index.html"
    read_only      = true
  }
  healthcheck {
    test         = ["CMD", "wget", "-q", "--spider", "http://127.0.0.1/"]
    interval     = "2s"
    timeout      = "2s"
    start_period = "2s"
    retries      = 15
  }
  wait         = true
  wait_timeout = 60
}

resource "docker_container" "test_client" {
  name    = "test-client"
  image   = docker_image.alpine.image_id
  command = ["sleep", "infinity"]
  networks_advanced {
    name = docker_network.validation.name
  }
  depends_on = [docker_container.web]
}

output "application_url" {
  value = "http://127.0.0.1:8081"
}

output "network_name" {
  value = docker_network.validation.name
}
