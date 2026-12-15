variable "project_id" {
  description = "The project to scan, or for an organization the host project of the scanner service account."
  type        = string
}

variable "act_principal" {
  description = "`act_principal` from Act's onboarding values."
  type        = string
}

variable "service_account_id" {
  description = "`service_account_id` from Act's onboarding values."
  type        = string
}

variable "connector_id" {
  description = "`connector_id` from Act's onboarding values."
  type        = string
}

variable "organization_id" {
  description = "The numeric ID of the organization to connect."
  type        = string
}

variable "external_id" {
  description = "`external_id` from Act's onboarding values, when Act issued one."
  type        = string
  default     = null
}
