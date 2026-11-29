terraform {
  required_version = ">= 1.5.0"
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "= 6.37.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "= 2.38.0"
    }
  }
}

data "oci_identity_availability_domain" "ad" {
  compartment_id = var.tenancy_ocid
  ad_number      = var.availability_domain
}

data "oci_core_images" "oracle_linux_8" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Oracle Linux"
  operating_system_version = "8"
  shape                    = var.bastion_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

data "oci_objectstorage_namespace" "ns" {
  compartment_id = var.tenancy_ocid
}

data "oci_containerengine_cluster_kube_config" "oke_kubeconfig" {
  cluster_id    = oci_containerengine_cluster.OCIGOAT_cluster.id
  token_version = "2.0.0"

  depends_on = [
    oci_containerengine_node_pool.OCIGOAT_nodepool,
  ]
}

locals {
  image_id = var.bastion_image_id != "" ? var.bastion_image_id : data.oci_core_images.oracle_linux_8.images[0].id

  compartment_id = oci_identity_compartment.OCIGOAT_compartment.id

  uploads_bucket_name = "${var.prefix}-hr-uploads"
  backups_bucket_name = "${var.prefix}-hr-backups"

  kube_config = data.oci_containerengine_cluster_kube_config.oke_kubeconfig.content
}

# ─── Compartment ─────────────────────────────────────────────────────────────

resource "oci_identity_compartment" "OCIGOAT_compartment" {
  compartment_id = var.compartment_ocid
  description    = "OCIGOAT Module 2 — OKE Container Infrastructure"
  name           = "${var.prefix}-m2-compartment"
  enable_delete  = true
}

# ─── Networking ──────────────────────────────────────────────────────────────

resource "oci_core_vcn" "OCIGOAT_OKE_VCN" {
  compartment_id = local.compartment_id
  cidr_blocks = [
    var.vcn_cidr,
  ]
  display_name = "OCIGOAT_OKE_VCN"
  dns_label    = "ocigoatokevcn"

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_internet_gateway" "OCIGOAT_IGW" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-oke-igw"
  enabled        = true

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_nat_gateway" "OCIGOAT_NAT" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-oke-nat"

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_service_gateway" "OCIGOAT_SVC" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-oke-svc-gw"

  services {
    service_id = data.oci_core_services.oci_services.services[0].id
  }

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

data "oci_core_services" "oci_services" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}

# ─── Route Tables ─────────────────────────────────────────────────────────────

resource "oci_core_route_table" "public_rt" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_internet_gateway.OCIGOAT_IGW.id
  }

  route_rules {
    destination       = data.oci_core_services.oci_services.services[0].cidr_block
    network_entity_id = oci_core_service_gateway.OCIGOAT_SVC.id
  }

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_route_table" "private_rt" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-private-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_nat_gateway.OCIGOAT_NAT.id
  }

  route_rules {
    destination       = data.oci_core_services.oci_services.services[0].cidr_block
    network_entity_id = oci_core_service_gateway.OCIGOAT_SVC.id
  }

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

# ─── Security Lists ──────────────────────────────────────────────────────────

resource "oci_core_security_list" "oke_public_sl" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-oke-public-sl"

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    description = "HTTP — public access to load balancer"

    tcp_options {
      min = 80
      max = 80
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    description = "HTTPS — public access to load balancer"

    tcp_options {
      min = 443
      max = 443
    }
  }

  # Intentionally public Kubernetes API for the isolated teaching lab.
  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options {
      min = 6443
      max = 6443
    }
  }
  ingress_security_rules {
    protocol = "6"
    source   = var.vcn_cidr
    tcp_options {
      min = 12250
      max = 12250
    }
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
    description = "Allow all egress"
  }

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_security_list" "oke_worker_sl" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-oke-worker-sl"

  ingress_security_rules {
    protocol    = "all"
    source      = var.vcn_cidr
    description = "Allow all from VCN CIDR"
  }

  ingress_security_rules {
    protocol    = "6"
    source      = oci_core_subnet.bastion.cidr_block
    description = "SSH from bastion only"

    tcp_options {
      min = 22
      max = 22
    }
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
    description = "Allow all egress"
  }

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_security_list" "oke_service_sl" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-oke-service-sl"

  ingress_security_rules {
    protocol    = "all"
    source      = var.vcn_cidr
    description = "Allow all from VCN CIDR (internal services)"
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
    description = "Allow all egress"
  }

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_security_list" "bastion_sl" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name   = "${var.prefix}-bastion-sl"

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    description = "SSH — intentionally open to the world (VULNERABILITY)"

    tcp_options {
      min = 22
      max = 22
    }
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
    description = "Allow all egress"
  }

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

# ─── Subnets ──────────────────────────────────────────────────────────────────

resource "oci_core_subnet" "oke_public" {
  compartment_id             = local.compartment_id
  vcn_id                     = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name               = "oke-public"
  cidr_block                 = "10.0.0.0/24"
  dns_label                  = "okepub"
  route_table_id             = oci_core_route_table.public_rt.id
  security_list_ids          = [oci_core_security_list.oke_public_sl.id]
  prohibit_public_ip_on_vnic = false

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_subnet" "oke_worker" {
  compartment_id             = local.compartment_id
  vcn_id                     = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name               = "oke-worker"
  cidr_block                 = "10.0.1.0/24"
  dns_label                  = "okeworker"
  route_table_id             = oci_core_route_table.private_rt.id
  security_list_ids          = [oci_core_security_list.oke_worker_sl.id]
  prohibit_public_ip_on_vnic = true

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_subnet" "oke_service" {
  compartment_id             = local.compartment_id
  vcn_id                     = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name               = "oke-service"
  cidr_block                 = "10.0.2.0/24"
  dns_label                  = "okesvc"
  route_table_id             = oci_core_route_table.private_rt.id
  security_list_ids          = [oci_core_security_list.oke_service_sl.id]
  prohibit_public_ip_on_vnic = true

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_core_subnet" "bastion" {
  compartment_id             = local.compartment_id
  vcn_id                     = oci_core_vcn.OCIGOAT_OKE_VCN.id
  display_name               = "bastion"
  cidr_block                 = "10.0.3.0/24"
  dns_label                  = "bastion"
  route_table_id             = oci_core_route_table.public_rt.id
  security_list_ids          = [oci_core_security_list.bastion_sl.id]
  prohibit_public_ip_on_vnic = false

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

# ─── IAM Dynamic Groups ─────────────────────────────────────────────────────

resource "oci_identity_dynamic_group" "OCIGOAT_oke_workers_dg" {
  compartment_id = var.tenancy_ocid
  description    = "OCIGOAT — matches OKE worker nodes in the compartment (over-privileged)"
  name           = "${var.prefix}-oke-workers-dg"
  matching_rule  = "ALL {instance.compartment.id = '${local.compartment_id}'}"
}

resource "oci_identity_dynamic_group" "OCIGOAT_bastion_dg" {
  compartment_id = var.tenancy_ocid
  description    = "OCIGOAT — matches bastion instance"
  name           = "${var.prefix}-bastion-dg"
  matching_rule  = "ANY {instance.id = '${oci_core_instance.OCIGOAT_bastion.id}'}"

  depends_on = [
    oci_core_instance.OCIGOAT_bastion,
  ]
}

# ─── IAM Policies ────────────────────────────────────────────────────────────

resource "oci_identity_policy" "OCIGOAT_oke_policy" {
  compartment_id = local.compartment_id
  description    = "OCIGOAT — wildcard policy for OKE workers (VULNERABILITY: manage all-resources)"
  name           = "${var.prefix}-oke-policy"

  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_oke_workers_dg.name} to manage all-resources in compartment id ${local.compartment_id}",
  ]
}

resource "oci_identity_policy" "OCIGOAT_bastion_policy" {
  compartment_id = local.compartment_id
  description    = "OCIGOAT — over-privileged bastion policy"
  name           = "${var.prefix}-bastion-policy"

  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_bastion_dg.name} to manage clusters in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_bastion_dg.name} to manage container-instances in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_bastion_dg.name} to manage objectstoragebuckets in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_bastion_dg.name} to manage dynamic-groups in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_bastion_dg.name} to manage policies in compartment id ${local.compartment_id}",
  ]

  depends_on = [
    oci_identity_dynamic_group.OCIGOAT_bastion_dg,
  ]
}

# ─── OCI Container Registry ─────────────────────────────────────────────────

resource "oci_artifacts_container_repository" "hr_payroll" {
  compartment_id = local.compartment_id
  display_name   = "${var.prefix}/hr-payroll"
  is_public      = true

  freeform_tags = {
    "OCIGOAT"   = "Module-2"
    "misconfig" = "public container repository"
  }
}

resource "oci_artifacts_container_repository" "mysql" {
  compartment_id = local.compartment_id
  display_name   = "${var.prefix}/mysql"
  is_public      = false

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

# ─── OKE Cluster ─────────────────────────────────────────────────────────────

resource "oci_containerengine_cluster" "OCIGOAT_cluster" {
  compartment_id     = local.compartment_id
  kubernetes_version = var.oke_kubernetes_version
  name               = "${var.prefix}-cluster"
  vcn_id             = oci_core_vcn.OCIGOAT_OKE_VCN.id

  endpoint_config {
    subnet_id            = oci_core_subnet.oke_public.id
    is_public_ip_enabled = true
  }

  options {
    service_lb_subnet_ids = [oci_core_subnet.oke_public.id]

    add_ons {
      is_kubernetes_dashboard_enabled = false
      is_tiller_enabled               = false
    }

    kubernetes_network_config {
      pods_cidr     = "10.244.0.0/16"
      services_cidr = "10.96.0.0/16"
    }
  }

  freeform_tags = {
    "OCIGOAT"   = "Module-2"
    "misconfig" = "public cluster endpoint"
  }
}

resource "oci_containerengine_node_pool" "OCIGOAT_nodepool" {
  cluster_id         = oci_containerengine_cluster.OCIGOAT_cluster.id
  compartment_id     = local.compartment_id
  kubernetes_version = var.oke_kubernetes_version
  name               = "${var.prefix}-nodepool"
  node_shape         = var.node_pool_shape

  node_config_details {
    size = var.node_pool_size

    placement_configs {
      availability_domain = data.oci_identity_availability_domain.ad.name
      subnet_id           = oci_core_subnet.oke_worker.id
    }
  }

  node_source_details {
    image_id    = var.oke_node_image_id
    source_type = "IMAGE"
  }

  node_shape_config {
    ocpus         = 1
    memory_in_gbs = 8
  }

  ssh_public_key = var.ssh_public_key

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

# ─── Compute Instance (Bastion) ──────────────────────────────────────────────

resource "oci_core_instance" "OCIGOAT_bastion" {
  compartment_id      = local.compartment_id
  availability_domain = data.oci_identity_availability_domain.ad.name
  display_name        = "${var.prefix}-bastion"
  shape               = var.bastion_shape

  source_details {
    source_type             = "image"
    source_id               = local.image_id
    boot_volume_size_in_gbs = "50"
  }

  shape_config {
    ocpus         = 1
    memory_in_gbs = 8
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.bastion.id
    assign_public_ip = true
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data = base64encode(<<-CLOUDINIT
      #!/bin/bash
      set -e

      echo "=== OCIGOAT Module 2 Bastion Startup ==="

      sudo yum install -y python3 python3-pip jq
      sudo pip3 install oci-cli

      mkdir -p /home/opc/.kube

      oci ce cluster create-kubeconfig \
        --cluster-id ${oci_containerengine_cluster.OCIGOAT_cluster.id} \
        --file /home/opc/.kube/config \
        --region ${var.region} \
        --token-version 2.0.0 \
        --kube-endpoint PUBLIC_ENDPOINT

      echo 'alias k=kubectl' >> /home/opc/.bashrc

      chown -R opc:opc /home/opc/.kube /home/opc/.bashrc

      echo "=== OCIGOAT Bastion Ready ==="
      echo "Use kubectl to interact with the OKE cluster."
    CLOUDINIT
    )
  }

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

# ─── Object Storage ──────────────────────────────────────────────────────────

resource "oci_objectstorage_bucket" "hr_uploads" {
  compartment_id = local.compartment_id
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = local.uploads_bucket_name
  access_type    = "NoPublicAccess"
  storage_tier   = "Standard"

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_objectstorage_bucket" "hr_backups" {
  compartment_id = local.compartment_id
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = local.backups_bucket_name
  access_type    = "NoPublicAccess"
  storage_tier   = "Standard"

  freeform_tags = {
    "OCIGOAT" = "Module-2"
  }
}

resource "oci_objectstorage_preauthrequest" "backups_par" {
  bucket       = oci_objectstorage_bucket.hr_backups.name
  namespace    = data.oci_objectstorage_namespace.ns.namespace
  name         = "${var.prefix}-backups-read-par"
  access_type  = "ObjectRead"
  time_expires = "2035-01-01T00:00:00Z"
}

resource "oci_objectstorage_object" "db_dump" {
  bucket    = oci_objectstorage_bucket.hr_backups.name
  namespace = data.oci_objectstorage_namespace.ns.namespace
  object    = "db-backups/hr_payroll_dump.sql"
  content   = file("${path.module}/resources/dump.sql")
}

# ─── Kubernetes Resources ────────────────────────────────────────────────────

provider "oci" {
  tenancy_ocid     = var.tenancy_ocid
  user_ocid        = var.user_ocid
  fingerprint      = var.fingerprint
  private_key_path = pathexpand(var.private_key_path)
  region           = var.region
}

provider "kubernetes" {
  host                   = yamldecode(local.kube_config).clusters[0].cluster.server
  cluster_ca_certificate = base64decode(yamldecode(local.kube_config).clusters[0].cluster.certificate-authority-data)
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "oci"
    args        = ["ce", "cluster", "generate-token", "--cluster-id", oci_containerengine_cluster.OCIGOAT_cluster.id, "--region", var.region]
    env = {
      OCI_CLI_TENANCY     = var.tenancy_ocid
      OCI_CLI_USER        = var.user_ocid
      OCI_CLI_FINGERPRINT = var.fingerprint
      OCI_CLI_KEY_FILE    = pathexpand(var.private_key_path)
      OCI_CLI_AUTH        = "api_key"
    }
  }
}

resource "kubernetes_namespace" "hr_payroll" {
  metadata {
    name = "hr-payroll"
  }
}

resource "kubernetes_service_account" "hr_app_sa" {
  metadata {
    name      = "hr-app-sa"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }
}

resource "kubernetes_cluster_role_binding" "hr_app_admin" {
  metadata {
    name = "hr-app-cluster-admin"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "cluster-admin"
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account.hr_app_sa.metadata[0].name
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }
}

resource "kubernetes_config_map" "hr_config" {
  metadata {
    name      = "hr-config"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }

  data = {
    DB_HOST     = "mysql-service"
    DB_USER     = "root"
    DB_PASSWORD = ""
    DB_NAME     = "hr_payroll"
    APP_ENV     = "production"
    DEBUG_MODE  = "true"
  }
}

resource "kubernetes_secret" "hr_secrets" {
  metadata {
    name      = "hr-secrets"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }

  data = {
    db-password = ""
    api-key     = "ocigoat-insecure-api-key-12345"
    jwt-secret  = "T2BYL6#]zc>Byuzu"
  }
}

resource "kubernetes_deployment" "mysql" {
  metadata {
    name      = "mysql"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "mysql"
      }
    }

    template {
      metadata {
        labels = {
          app = "mysql"
        }
      }

      spec {
        container {
          name  = "mysql"
          image = "mysql:8.0"

          env {
            name  = "MYSQL_ALLOW_EMPTY_PASSWORD"
            value = "yes"
          }

          env {
            name  = "MYSQL_DATABASE"
            value = "hr_payroll"
          }
          # Deliberately weak lab DB access; never deploy outside the sandbox.
          env {
            name  = "MYSQL_ROOT_HOST"
            value = "%"
          }
          readiness_probe {
            exec { command = ["mysqladmin", "ping", "--host=127.0.0.1", "--user=root", "--silent"] }
            initial_delay_seconds = 10
            period_seconds        = 5
          }
          startup_probe {
            exec { command = ["mysqladmin", "ping", "--host=127.0.0.1", "--user=root", "--silent"] }
            failure_threshold = 60
            period_seconds    = 5
          }


          port {
            container_port = 3306
          }

          volume_mount {
            name       = "mysql-persistent-storage"
            mount_path = "/var/lib/mysql"
          }
        }

        volume {
          name = "mysql-persistent-storage"
          empty_dir {}
        }
      }
    }
  }
}

resource "kubernetes_service" "mysql_service" {
  metadata {
    name      = "mysql-service"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }

  spec {
    selector = {
      app = "mysql"
    }

    port {
      port        = 3306
      target_port = 3306
    }

    type = "ClusterIP"
  }
}

resource "kubernetes_deployment" "hr_app" {
  metadata {
    name      = "hr-app"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "hr-app"
      }
    }

    template {
      metadata {
        labels = {
          app = "hr-app"
        }
      }

      spec {
        service_account_name = kubernetes_service_account.hr_app_sa.metadata[0].name

        container {
          name  = "hr-app"
          image = var.hr_app_image

          port {
            container_port = 80
          }

          security_context {
            privileged = true
            capabilities {
              add = ["SYS_ADMIN"]
            }
          }

          env {
            name  = "DB_HOST"
            value = "mysql-service"
          }

          env {
            name  = "DB_USER"
            value = "root"
          }

          env {
            name  = "DB_PASSWORD"
            value = ""
          }

          env {
            name  = "DB_NAME"
            value = "hr_payroll"
          }

          volume_mount {
            name       = "uploads"
            mount_path = "/var/www/html/admin/uploads"
          }
        }

        volume {
          name = "uploads"
          empty_dir {}
        }
      }
    }
  }
}

resource "kubernetes_service" "hr_app_service" {
  metadata {
    name      = "hr-app-service"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }

  spec {
    selector = {
      app = "hr-app"
    }

    port {
      port        = 80
      target_port = 80
    }

    type = "LoadBalancer"
  }
}

resource "kubernetes_deployment" "admin_pod" {
  metadata {
    name      = "admin-tools"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "admin-tools"
      }
    }

    template {
      metadata {
        labels = {
          app = "admin-tools"
        }
      }

      spec {
        service_account_name = kubernetes_service_account.hr_app_sa.metadata[0].name

        container {
          name  = "admin"
          image = "alpine:latest"

          command = ["sleep", "infinity"]

          security_context {
            privileged = true
            capabilities {
              add = ["SYS_ADMIN", "NET_ADMIN"]
            }
          }
        }
      }
    }
  }
}
