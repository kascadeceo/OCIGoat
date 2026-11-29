output "bucket_name" {
  description = "Name of the vulnerable lab bucket."
  value       = oci_objectstorage_bucket.lab.name
}

output "par_access_uri" {
  description = "Relative PAR access URI. Treat as a bearer token."
  value       = oci_objectstorage_preauthrequest.leaky_reports.access_uri
  sensitive   = true
}

output "training_object_url" {
  description = "Full URL for the vulnerable training object. Treat as a bearer token."
  value       = "https://objectstorage.${var.region}.oraclecloud.com${oci_objectstorage_preauthrequest.leaky_reports.access_uri}${oci_objectstorage_object.sensitive_note.object}"
  sensitive   = true
}

output "training_object_path" {
  description = "Object path containing the lab flag."
  value       = oci_objectstorage_object.sensitive_note.object
}

output "warning" {
  description = "Safety warning for the learner."
  value       = "The PAR access URI is intentionally vulnerable. Destroy this module after training."
}
