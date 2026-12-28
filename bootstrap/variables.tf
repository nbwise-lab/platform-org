variable "alert_email" {
  description = "Recipient of budget and cost-anomaly alerts. Set TF_VAR_alert_email locally; a GitHub environment secret in CI."
  type        = string
  sensitive   = true # masked in plan/apply output, which is public in Actions logs

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.alert_email))
    error_message = "alert_email must be a valid email address."
  }
}

variable "monthly_budget_usd" {
  description = "Monthly cost reference in USD; informational only."
  type        = number
  default     = 1
}

variable "daily_budget_usd" {
  description = "Daily cost reference in USD; catches a forgotten stack within a day."
  type        = number
  default     = 0.01
}

variable "anomaly_threshold_usd" {
  description = "Minimum total impact in USD of a cost anomaly to be emailed."
  type        = number
  default     = 5
}
