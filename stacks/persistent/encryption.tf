# Kept apart from backend.tf so that the local-state bootstrap (backend.tf
# moved aside) still encrypts the state and plans.
terraform {
  # OpenTofu native state encryption (architecture §3.1). The state holds the
  # Customer Secret Keys in clear, so encryption is enforced.
  encryption {
    key_provider "pbkdf2" "main" {
      passphrase = var.state_passphrase
    }
    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }
    state {
      method   = method.aes_gcm.main
      enforced = true
    }
    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
  }
}
