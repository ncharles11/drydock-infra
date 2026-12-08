# Destroyed and recreated in DR scenario 2 (architecture §3.1, §9.2).
# Init: tofu init -backend-config=../backend.s3.tfbackend

terraform {
  backend "s3" {
    bucket = "drydock-tfstate"
    key    = "compute/terraform.tfstate"
  }
}
