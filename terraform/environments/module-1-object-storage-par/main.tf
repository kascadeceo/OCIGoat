terraform {
  required_version = ">= 1.5.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 6.0"
    }
  }
}

provider "oci" {
  region = var.region
}

module "module_1_object_storage_par" {
  source = "../../../modules/module-1-object-storage-par"

  compartment_ocid     = var.compartment_ocid
  namespace            = var.namespace
  region               = var.region
  lab_prefix           = var.lab_prefix
  par_expiration_hours = var.par_expiration_hours
}
