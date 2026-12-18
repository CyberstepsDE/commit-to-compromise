variable "prefix" {
  type        = string
  description = "Your short name (2-11 lowercase letters/digits). Everything is named after it."

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,10}$", var.prefix))
    error_message = "prefix must be 2-11 chars, lowercase letters/digits, starting with a letter."
  }
}

# Azure region for your resource group (<prefix>-sec-rg), which Terraform creates.
variable "location" {
  type        = string
  description = "Azure region for the resource group."
  default     = "westeurope"
}

# ── Phase 4 · Fix ───────────────────────────────────────────────────────────
# Everything ships insecure (hardened = false). In the Fix phase you flip this
# to true and re-apply. It closes the whole chain in one move:
#   - containers may no longer be public         (stops the public-asset leak)
#   - access keys and SAS tokens are turned off   (stops the token and key abuse)
# After that, re-run the attack: every step fails.
variable "hardened" {
  type        = bool
  description = "false = Acme's original insecure config. true = the hardened config (Phase 4)."
  # Phase 4: secure by default. Checkov renders ternaries with this default, so
  # the IaC gate only passes once the hardened branch is the default.
  default = true
}
