output "frontend_url" {
  description = "URL for the React frontend via API Gateway"
  value       = "${oci_apigateway_deployment.blog_api_deployment.endpoint}/react"
}

output "api_url" {
  description = "Base URL for the backend API via API Gateway"
  value       = oci_apigateway_deployment.blog_api_deployment.endpoint
}

output "compute_public_ip" {
  description = "Public IP of the dev compute instance"
  value       = oci_core_instance.OCIGOAT_DEV_INSTANCE.public_ip
}

output "dev_bucket_url" {
  description = "URL of the public dev Object Storage bucket"
  value       = "https://objectstorage.${var.region}.oraclecloud.com/n/${data.oci_objectstorage_namespace.ns.namespace}/b/${local.dev_bucket_name}/o/"
}

output "production_bucket_url" {
  description = "URL of the public production Object Storage bucket"
  value       = "https://objectstorage.${var.region}.oraclecloud.com/n/${data.oci_objectstorage_namespace.ns.namespace}/b/${local.production_bucket_name}/o/"
}

output "state_bucket_url" {
  description = "Name of the private state bucket"
  value       = local.state_bucket_name
}

output "blog_users_table" {
  description = "Name of the NoSQL users table"
  value       = oci_nosql_table.blog_users.name
}

output "blog_posts_table" {
  description = "Name of the NoSQL posts table"
  value       = oci_nosql_table.blog_posts.name
}

output "par_access_url" {
  description = "Pre-authenticated request URL for the dev bucket (deliberately overlong expiry)"
  value       = "https://objectstorage.${var.region}.oraclecloud.com${oci_objectstorage_preauthrequest.dev_blog_par.access_uri}"
}

output "lab_compartment_id" {
  value = local.compartment_id
}
output "namespace" {
  value = data.oci_objectstorage_namespace.ns.namespace
}
