terraform {
  required_version = ">= 1.5.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "= 6.37.0"
    }
  }
}

# Resource Manager supplies its own authentication. Local CLI users configure
# OCI provider authentication externally; no API keys belong in this bundle.
provider "oci" {
  tenancy_ocid = var.expected_tenancy_ocid
  region       = var.region
}

variable "expected_tenancy_ocid" {
  type        = string
  description = "Expected disposable OCI lab tenancy, supplied explicitly."
  validation {
    condition     = can(regex("^ocid1\\.tenancy\\.oc1\\.", var.expected_tenancy_ocid))
    error_message = "Supply an explicit commercial-realm OCI lab tenancy OCID."
  }
}

variable "compartment_ocid" {
  type        = string
  description = "Existing dedicated lab compartment; this scenario never creates or imports a compartment."
  validation {
    condition     = can(regex("^ocid1\\.compartment\\.oc1\\.", var.compartment_ocid))
    error_message = "An existing non-root lab compartment OCID is required."
  }
}

variable "region" {
  type        = string
  default     = "us-ashburn-1"
  description = "OCI commercial-realm region."
}

variable "run_id" {
  type        = string
  description = "Unique ownership and naming ID. Never reuse for a concurrent run."
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,47}$", var.run_id))
    error_message = "run_id must be 3–48 lowercase letters, digits, or hyphens."
  }
}

variable "expires_at" {
  type        = string
  description = "RFC3339 expiry tag. An external TTL worker is still required; this tag does not delete resources."
  validation {
    condition     = can(timecmp(var.expires_at, "2000-01-01T00:00:00Z"))
    error_message = "expires_at must be an RFC3339 timestamp."
  }
}

variable "lab_mode" {
  type        = bool
  description = "Explicit acknowledgment that the selected tenancy/compartment is a disposable lab."
  validation {
    condition     = var.lab_mode
    error_message = "lab_mode must be true."
  }
}

variable "secure_mode" {
  type        = bool
  default     = false
  description = "False intentionally permits anonymous object reads; true makes the bucket private."
}

data "oci_objectstorage_namespace" "lab" {
  compartment_id = var.expected_tenancy_ocid
}

resource "oci_objectstorage_bucket" "OCIGOAT_exposure" {
  compartment_id = var.compartment_ocid
  namespace      = data.oci_objectstorage_namespace.lab.namespace
  name           = "ocigoat-${var.run_id}-exposure"
  access_type    = var.secure_mode ? "NoPublicAccess" : "ObjectReadWithoutList"
  storage_tier   = "Standard"

  freeform_tags = {
    project    = "ocigoat"
    scenario   = "oci-object-exposure"
    owner      = "kascade-lab"
    run_id     = var.run_id
    expires_at = var.expires_at
  }
}

resource "oci_objectstorage_object" "OCIGOAT_synthetic_record" {
  namespace    = data.oci_objectstorage_namespace.lab.namespace
  bucket       = oci_objectstorage_bucket.OCIGOAT_exposure.name
  object       = "exercise/synthetic-record.txt"
  content_type = "text/plain"
  content      = "OCIGOAT_SYNTHETIC_TRAINING_ONLY\nrun_id=${var.run_id}\nNo customer data. Not a per-team CTF flag.\n"
}

output "anonymous_object_url" {
  value = format("https://objectstorage.%s.oraclecloud.com/n/%s/b/%s/o/%s",
    var.region,
    urlencode(data.oci_objectstorage_namespace.lab.namespace),
    urlencode(oci_objectstorage_bucket.OCIGOAT_exposure.name),
    urlencode(oci_objectstorage_object.OCIGOAT_synthetic_record.object)
  )
}

output "authorized_read" {
  value = {
    namespace = data.oci_objectstorage_namespace.lab.namespace
    bucket    = oci_objectstorage_bucket.OCIGOAT_exposure.name
    object    = oci_objectstorage_object.OCIGOAT_synthetic_record.object
  }
}

output "verification_status" {
  value = "Unverified live candidate. Secure mode and anonymous-read checks do not certify telemetry, legitimate access, cost, TTL enforcement, or cleanup."
}
