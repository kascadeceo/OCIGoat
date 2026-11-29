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
  description = "SSH public key for compute instances and OKE nodes"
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
  default     = "10.0.0.0/16"
}

variable "availability_domain" {
  description = "Availability domain number (1-based). Defaults to the first AD."
  type        = number
  default     = 1
}

variable "oke_kubernetes_version" {
  description = "Kubernetes version for the OKE cluster"
  type        = string
}

variable "node_pool_size" {
  description = "Number of nodes in the OKE node pool"
  type        = number
  default     = 2
}

variable "node_pool_shape" {
  description = "Shape for OKE worker nodes"
  type        = string
  default     = "VM.Standard.E3.Flex"
}

variable "bastion_shape" {
  description = "Shape for the bastion compute instance"
  type        = string
  default     = "VM.Standard.E3.Flex"
}

variable "bastion_image_id" {
  description = "OCID of the Oracle Linux 8 image for the bastion. If empty, the latest OL8 image is looked up."
  type        = string
  default     = ""
}

variable "oke_node_image_id" {
  description = "Explicit OKE-compatible worker image OCID matching the selected Kubernetes version and node shape; a generic bastion OS image is not sufficient."
  type        = string
}

variable "hr_app_image" {
  description = "Built and published lab HR image URI, including tag or digest. Build modules/module-2/src; push is a separate authorized action."
  type        = string
  validation {
    condition     = can(regex("^[^[:space:]]+[:@][^[:space:]]+$", var.hr_app_image))
    error_message = "Supply an explicit HR application image with tag or digest."
  }
}
