variable "tenancy_ocid" {
  description = "OCI Tenancy OCID"
  type        = string
}

variable "user_ocid" {
  description = "OCI User OCID"
  type        = string
}

variable "fingerprint" {
  description = "API Key fingerprint"
  type        = string
}

variable "private_key_path" {
  description = "Path to OCI API private key PEM file"
  type        = string
  default     = "~/.oci/oci_api_key.pem"
}

variable "region" {
  description = "OCI region for resource deployment"
  type        = string
  default     = "us-ashburn-1"
}

variable "compartment_ocid" {
  description = "Parent compartment OCID — OCIGOAT compartment will be created as a child"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key for the compute instance"
  type        = string
}

variable "prefix" {
  description = "Prefix for all resource names"
  type        = string
  default     = "ocigoat"
}

variable "vcn_cidr" {
  description = "CIDR block for the VCN"
  type        = string
  default     = "192.168.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR block for the public subnet"
  type        = string
  default     = "192.168.0.0/24"
}

variable "jwt_secret" {
  description = "Hardcoded JWT secret (intentionally insecure — mirrors AWSGoat)"
  type        = string
  default     = "T2BYL6#]zc>Byuzu"
}

variable "availability_domain" {
  description = "Availability domain number (1-based). Defaults to the first AD."
  type        = number
  default     = 1
}

variable "instance_shape" {
  description = "Compute instance shape"
  type        = string
  default     = "VM.Standard.E2.1.Micro"
}

variable "instance_image_id" {
  description = "OCID of the Oracle Linux 8 image. If empty, the latest OL8 image is looked up."
  type        = string
  default     = ""
}

variable "frontend_image" {
  type        = string
  description = "User-built frontend Function image in OCIR; same region as the lab"
}
variable "backend_image" {
  type        = string
  description = "User-built backend Function image in OCIR; same region as the lab"
}
