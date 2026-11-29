terraform {
  required_version = ">= 1.5.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 6.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.13"
    }
  }
}

locals {
  bucket_name = "${var.lab_prefix}-module-1-par"
  expires_at  = timeadd(time_static.lab_start.rfc3339, "${var.par_expiration_hours}h")
}

resource "time_static" "lab_start" {
  triggers = {
    bucket_name = local.bucket_name
  }
}

resource "oci_objectstorage_bucket" "lab" {
  compartment_id = var.compartment_ocid
  namespace      = var.namespace
  name           = local.bucket_name
  access_type    = "NoPublicAccess"
  storage_tier   = "Standard"

  freeform_tags = {
    project = "OCIGoat"
    module  = "module-1-object-storage-par"
    purpose = "vulnerable-training-lab"
  }
}

resource "oci_objectstorage_object" "public_note" {
  namespace    = var.namespace
  bucket       = oci_objectstorage_bucket.lab.name
  object       = "public/welcome.txt"
  content_type = "text/plain"
  content      = "Welcome to OCIGoat Module 1. The interesting object is not this one.\n"
}

resource "oci_objectstorage_object" "sensitive_note" {
  namespace    = var.namespace
  bucket       = oci_objectstorage_bucket.lab.name
  object       = "reports/quarterly-risk-summary.txt"
  content_type = "text/plain"
  content      = "OCIGOAT_FLAG{par_urls_are_bearer_tokens}\nTraining note: never place real secrets in this lab.\n"
}

resource "oci_objectstorage_preauthrequest" "leaky_reports" {
  namespace    = var.namespace
  bucket       = oci_objectstorage_bucket.lab.name
  name         = "${var.lab_prefix}-module-1-leaky-reports"
  access_type  = "AnyObjectRead"
  time_expires = local.expires_at

  depends_on = [
    oci_objectstorage_object.public_note,
    oci_objectstorage_object.sensitive_note
  ]
}
