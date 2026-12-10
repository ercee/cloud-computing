variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "northeurope"
}

variable "swa_location" {
  description = "Static Web Apps supports only a few regions."
  type        = string
  default     = "centralus"
}

variable "suffix" {
  description = "Short unique suffix for globally unique names."
  type        = string
  default     = "dea73b"
}
