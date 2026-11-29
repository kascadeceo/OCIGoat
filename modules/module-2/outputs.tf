output "hr_app_url" {
  description = "External URL of the HR Payroll application via LoadBalancer"
  value       = "http://${kubernetes_service.hr_app_service.status[0].load_balancer[0].ingress[0].ip}"
}

output "bastion_public_ip" {
  description = "Public IP of the bastion compute instance"
  value       = oci_core_instance.OCIGOAT_bastion.public_ip
}

output "oke_cluster_ocid" {
  description = "OCID of the OKE cluster"
  value       = oci_containerengine_cluster.OCIGOAT_cluster.id
}

output "backup_par_url" {
  description = "Pre-authenticated request URL for the backups bucket (VULNERABILITY: long-lived bearer access, ObjectRead)"
  value       = "https://objectstorage.${var.region}.oraclecloud.com${oci_objectstorage_preauthrequest.backups_par.access_uri}"
}

output "cluster_endpoint" {
  description = "Public endpoint of the OKE cluster (VULNERABILITY: should be private)"
  value       = oci_containerengine_cluster.OCIGOAT_cluster.endpoints[0].public_endpoint
}

output "deployment_instructions" {
  description = "Post-apply verification remains required."
  value       = "Use hr_app_url and /login.php. The image must be built/pushed before this apply. The app seeds its isolated MySQL schema once at startup. Observe pod readiness and verify login, teaching paths and cleanup; Verify exercise behavior separately from infrastructure creation."
}
