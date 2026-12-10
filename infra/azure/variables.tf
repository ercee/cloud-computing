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

variable "admin_object_id" {
  description = "Entra object id of the human admin who manages the vault."
  type        = string
  default     = "2a86ad61-8b19-424f-8015-f8364132314a"
}
