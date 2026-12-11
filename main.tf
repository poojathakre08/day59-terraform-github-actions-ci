terraform {
  required_version = ">= 1.5.0"
}

resource "local_file" "demo" {
  content                  = "DevOps Winter Arc Day 59"
  filename = "${path.module}/hello.txt"
}