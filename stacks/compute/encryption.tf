# Kept apart from backend.tf so that the local-state bootstrap (backend.tf
# moved aside) still encrypts the state and plans.
terraform {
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
    # The persistent stack's state is encrypted with the same passphrase.
    remote_state_data_sources {
      default {
        method = method.aes_gcm.main
      }
    }
  }
}
