# State backend: OCI Object Storage through its S3-compatible API (architecture §3.1).
#
# Chicken-and-egg: this stack creates the `drydock-tfstate` bucket itself.
# First bootstrap only:
#   1. mv backend.tf backend.tf.off && tofu init && tofu apply      (local state)
#   2. mv backend.tf.off backend.tf
#   3. tofu init -migrate-state -backend-config=../backend.s3.tfbackend
# The endpoint, region and credentials are supplied through the partial
# configuration file (see ../backend.s3.tfbackend.example), never committed.

terraform {
  backend "s3" {
    bucket = "drydock-tfstate"
    key    = "persistent/terraform.tfstate"
  }
}
