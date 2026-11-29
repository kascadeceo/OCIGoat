variable "compartment_ocid" {
  description = "Dedicated lab compartment OCID."
  type        = string
}

variable "namespace" {
  description = "Object Storage namespace for the tenancy."
  type        = string
}

variable "region" {
  description = "OCI region."
  type        = string
}

variable "lab_prefix" {
  description = "Prefix applied to lab resources."
  type        = string
  default     = "ocigoat"
}

variable "par_expiration_hours" {
  description = "How long the vulnerable PAR remains valid."
  type        = number
  default     = 24

  validation {
    condition     = var.par_expiration_hours > 0 && var.par_expiration_hours <= 168
    error_message = "par_expiration_hours must be between 1 and 168."
  }
}
