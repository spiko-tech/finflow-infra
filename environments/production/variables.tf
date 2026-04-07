variable "db_password" {
  type        = string
  description = "RDS master password"
  default     = "finflow-prod-2024!"
}

variable "banking_api_key" {
  type    = string
  default = "sk_live_bk_9f8a7b6c5d4e3f2a1b0c"
}

variable "kyc_api_key" {
  type    = string
  default = "kyc_prod_ak_1a2b3c4d5e6f7g8h"
}
