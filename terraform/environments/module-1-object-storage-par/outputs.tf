output "bucket_name" {
  value = module.module_1_object_storage_par.bucket_name
}

output "par_access_uri" {
  value     = module.module_1_object_storage_par.par_access_uri
  sensitive = true
}

output "training_object_url" {
  value     = module.module_1_object_storage_par.training_object_url
  sensitive = true
}

output "training_object_path" {
  value = module.module_1_object_storage_par.training_object_path
}

output "warning" {
  value = module.module_1_object_storage_par.warning
}
