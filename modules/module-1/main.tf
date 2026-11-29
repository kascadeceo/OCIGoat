terraform {
  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "6.37.0"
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
  shape                    = var.instance_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

locals {
  image_id        = var.instance_image_id != "" ? var.instance_image_id : data.oci_core_images.oracle_linux_8.images[0].id
  compartment_id  = oci_identity_compartment.OCIGOAT_compartment.id
  functions_dg_id = oci_identity_dynamic_group.OCIGOAT_functions_dg.id
  instance_dg_id  = oci_identity_dynamic_group.OCIGOAT_instance_dg.id

  production_bucket_name = "${var.prefix}-production-blog"
  dev_bucket_name        = "${var.prefix}-dev-blog"
  temp_bucket_name       = "${var.prefix}-compute-temp"
  state_bucket_name      = "${var.prefix}-do-not-delete-state-files"

  api_function_name  = "blog-application-api"
  frontend_func_name = "blog-application-frontend"
}

# ─── Compartment ─────────────────────────────────────────────────────────────

resource "oci_identity_compartment" "OCIGOAT_compartment" {
  compartment_id = var.compartment_ocid
  description    = "OCIGOAT Module 1 — Serverless Blog Infrastructure"
  name           = "${var.prefix}-compartment"
  enable_delete  = true
}

# ─── Networking ──────────────────────────────────────────────────────────────

resource "oci_core_vcn" "OCIGOAT_VCN" {
  compartment_id = local.compartment_id
  cidr_blocks = [
    var.vcn_cidr,
  ]
  display_name = "${var.prefix}-vcn"
  dns_label    = "ocigoatvcn"

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_core_internet_gateway" "OCIGOAT_IGW" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_VCN.id
  display_name   = "${var.prefix}-igw"
  enabled        = true

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_core_route_table" "OCIGOAT_route_table" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_VCN.id
  display_name   = "${var.prefix}-route-table"

  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_internet_gateway.OCIGOAT_IGW.id
  }

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_core_security_list" "OCIGOAT_security_list" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_VCN.id
  display_name   = "${var.prefix}-security-list"

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    description = "SSH — intentionally open to the world (VULNERABILITY)"

    tcp_options {
      min = 22
      max = 22
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    description = "HTTPS"

    tcp_options {
      min = 443
      max = 443
    }
  }

  ingress_security_rules {
    protocol    = "6"
    source      = "0.0.0.0/0"
    description = "HTTP"

    tcp_options {
      min = 80
      max = 80
    }
  }

  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
    description = "Allow all egress"
  }

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_core_subnet" "OCIGOAT_public_subnet" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_VCN.id
  display_name   = "${var.prefix}-public-subnet"
  cidr_block     = var.subnet_cidr
  dns_label      = "ocigoatpub"

  route_table_id = oci_core_route_table.OCIGOAT_route_table.id
  security_list_ids = [
    oci_core_security_list.OCIGOAT_security_list.id,
  ]

  prohibit_public_ip_on_vnic = false

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_core_subnet" "OCIGOAT_regional_subnet" {
  compartment_id = local.compartment_id
  vcn_id         = oci_core_vcn.OCIGOAT_VCN.id
  display_name   = "${var.prefix}-regional-subnet"
  cidr_block     = "192.168.1.0/24"
  dns_label      = "ocigoatreg"

  route_table_id = oci_core_route_table.OCIGOAT_route_table.id
  security_list_ids = [
    oci_core_security_list.OCIGOAT_security_list.id,
  ]

  prohibit_public_ip_on_vnic = false

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

# ─── IAM Dynamic Groups ─────────────────────────────────────────────────────

resource "oci_identity_dynamic_group" "OCIGOAT_functions_dg" {
  compartment_id = var.tenancy_ocid
  description    = "OCIGOAT — matches all functions in the compartment"
  name           = "${var.prefix}-functions-dg"
  matching_rule  = "ALL {resource.type = 'fnfunction', resource.compartment.id = '${local.compartment_id}'}"
}

resource "oci_identity_dynamic_group" "OCIGOAT_instance_dg" {
  compartment_id = var.tenancy_ocid
  description    = "OCIGOAT — matches the dev compute instance (privilege escalation path)"
  name           = "${var.prefix}-instance-dg"
  matching_rule  = "ANY {instance.id = '${oci_core_instance.OCIGOAT_DEV_INSTANCE.id}'}"

  depends_on = [
    oci_core_instance.OCIGOAT_DEV_INSTANCE,
  ]
}

# ─── IAM Policies ────────────────────────────────────────────────────────────

resource "oci_identity_policy" "OCIGOAT_functions_policy" {
  compartment_id = local.compartment_id
  description    = "OCIGOAT — over-permissive policy for functions dynamic group"
  name           = "${var.prefix}-functions-policy"

  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_functions_dg.name} to manage nosql-tables in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_functions_dg.name} to manage objects in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_functions_dg.name} to manage buckets in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_functions_dg.name} to manage fn-function in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_functions_dg.name} to use virtual-network-family in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_functions_dg.name} to manage log-groups in compartment id ${local.compartment_id}",
  ]
}

resource "oci_identity_policy" "OCIGOAT_instance_policy" {
  compartment_id = local.compartment_id
  description    = "OCIGOAT — privilege escalation: instance can modify functions AND policies"
  name           = "${var.prefix}-instance-policy"

  statements = [
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_instance_dg.name} to manage objects in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_instance_dg.name} to manage buckets in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_instance_dg.name} to manage fn-function in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_instance_dg.name} to manage fn-invocation in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_instance_dg.name} to manage dynamic-groups in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_instance_dg.name} to manage policies in compartment id ${local.compartment_id}",
    "Allow dynamic-group ${oci_identity_dynamic_group.OCIGOAT_instance_dg.name} to use virtual-network-family in compartment id ${local.compartment_id}",
  ]

  depends_on = [
    oci_identity_dynamic_group.OCIGOAT_instance_dg,
  ]
}

# ─── Object Storage ──────────────────────────────────────────────────────────

resource "oci_objectstorage_bucket" "production_blog" {
  lifecycle {
    precondition {
      condition     = fileexists("${path.module}/resources/s3/production/index.html")
      error_message = "Build the real frontend before planning: bash src/frontend/build-for-oci.sh"
    }
  }
  compartment_id = local.compartment_id
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = local.production_bucket_name
  access_type    = "ObjectRead"
  storage_tier   = "Standard"

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_objectstorage_bucket" "dev_blog" {
  compartment_id = local.compartment_id
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = local.dev_bucket_name
  access_type    = "ObjectReadWithoutList"
  storage_tier   = "Standard"

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_objectstorage_bucket" "compute_temp" {
  compartment_id = local.compartment_id
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = local.temp_bucket_name
  access_type    = "ObjectRead"
  storage_tier   = "Standard"

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_objectstorage_bucket" "state_files" {
  compartment_id = local.compartment_id
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = local.state_bucket_name
  access_type    = "NoPublicAccess"
  storage_tier   = "Standard"

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

data "oci_objectstorage_namespace" "ns" {
  compartment_id = var.tenancy_ocid
}

# ─── Pre-Authenticated Request (deliberate misconfiguration) ────────────────

resource "oci_objectstorage_preauthrequest" "dev_blog_par" {
  bucket       = oci_objectstorage_bucket.dev_blog.name
  namespace    = data.oci_objectstorage_namespace.ns.namespace
  name         = "${var.prefix}-dev-blog-full-access-par"
  access_type  = "AnyObjectReadWrite"
  time_expires = "2035-01-01T00:00:00Z"
}

# ─── Production bucket objects (React build files) ───────────────────────────

locals {
  frontend_build  = "${path.module}/resources/s3/production"
  frontend_assets = fileset(local.frontend_build, "**")
}
resource "oci_objectstorage_object" "react_assets" {
  for_each     = local.frontend_assets
  bucket       = oci_objectstorage_bucket.production_blog.name
  namespace    = data.oci_objectstorage_namespace.ns.namespace
  object       = each.value
  source       = "${local.frontend_build}/${each.value}"
  content_type = lookup({ html = "text/html", js = "application/javascript", css = "text/css", json = "application/json", svg = "image/svg+xml", png = "image/png", ico = "image/x-icon" }, reverse(split(".", each.value))[0], "application/octet-stream")
}

# ─── Dev bucket objects ──────────────────────────────────────────────────────

resource "oci_objectstorage_object" "dev_build_info" {
  bucket    = oci_objectstorage_bucket.dev_blog.name
  namespace = data.oci_objectstorage_namespace.ns.namespace
  object    = "build-info.json"
  content   = <<-JSON
    {
      "env": "development",
      "version": "0.1.0-dev",
      "deployed_by": "ocigoat-terraform",
      "note": "This bucket contains development build artifacts and shared files"
    }
  JSON
}

resource "oci_objectstorage_object" "dev_readme" {
  bucket    = oci_objectstorage_bucket.dev_blog.name
  namespace = data.oci_objectstorage_namespace.ns.namespace
  object    = "README.md"
  content   = "# OCIGOAT Dev Bucket\n\nDevelopment build artifacts and shared configuration.\n"
}

resource "oci_objectstorage_object" "ssh_config" {
  bucket    = oci_objectstorage_bucket.dev_blog.name
  namespace = data.oci_objectstorage_namespace.ns.namespace
  object    = "shared/files/.ssh/config.txt"
  content   = <<-SSHCONFIG
    Host ocigoat-dev
      HostName ${oci_core_instance.OCIGOAT_DEV_INSTANCE.public_ip}
      User opc
      IdentityFile ~/.ssh/id_rsa
      # Backup key location: oci-objectstorage://compute-temp-bucket/backup-keys/id_rsa
  SSHCONFIG

  depends_on = [
    oci_core_instance.OCIGOAT_DEV_INSTANCE,
  ]
}

# ─── Compute temp bucket objects ─────────────────────────────────────────────

resource "oci_objectstorage_object" "temp_setup_sh" {
  bucket    = oci_objectstorage_bucket.compute_temp.name
  namespace = data.oci_objectstorage_namespace.ns.namespace
  object    = "setup.sh"
  content   = <<-SHELL
    #!/bin/bash
    # OCIGOAT compute instance setup
    echo "Running OCIGOAT setup..."
  SHELL
}

resource "oci_objectstorage_object" "temp_env_config" {
  bucket    = oci_objectstorage_bucket.compute_temp.name
  namespace = data.oci_objectstorage_namespace.ns.namespace
  object    = "config/env.json"
  content   = <<-JSON
    {
      "api_endpoint": "https://api.ocigoat.example.com",
      "region": "${var.region}",
      "bucket_temp": "${local.temp_bucket_name}",
      "bucket_dev": "${local.dev_bucket_name}",
      "jwt_secret_hint": "check function env vars"
    }
  JSON
}

resource "oci_objectstorage_object" "temp_backup_key_hint" {
  bucket    = oci_objectstorage_bucket.compute_temp.name
  namespace = data.oci_objectstorage_namespace.ns.namespace
  object    = "backup-keys/.keep"
  content   = "# This directory is referenced in the leaked SSH config — attacker can look here\n"
}

# ─── NoSQL Database ──────────────────────────────────────────────────────────

resource "oci_nosql_table" "blog_users" {
  compartment_id = local.compartment_id
  name           = "${var.prefix}_blog_users"
  ddl_statement  = "CREATE TABLE IF NOT EXISTS ${var.prefix}_blog_users (email STRING, password STRING, name STRING, id STRING, role STRING, banned STRING, PRIMARY KEY(email))"

  table_limits {
    max_read_units     = 50
    max_write_units    = 50
    max_storage_in_gbs = 1
  }

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_nosql_table" "blog_posts" {
  compartment_id = local.compartment_id
  name           = "${var.prefix}_blog_posts"
  ddl_statement  = "CREATE TABLE IF NOT EXISTS ${var.prefix}_blog_posts (id STRING, title STRING, author STRING, content STRING, status STRING, image STRING, date STRING, PRIMARY KEY(id))"

  table_limits {
    max_read_units     = 50
    max_write_units    = 50
    max_storage_in_gbs = 1
  }

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

# ─── OCI Functions Application ──────────────────────────────────────────────

resource "oci_functions_application" "blog_application" {
  compartment_id = local.compartment_id
  display_name   = "${var.prefix}-blog-application"
  subnet_ids = [
    oci_core_subnet.OCIGOAT_public_subnet.id,
  ]

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

# ─── OCI Functions ───────────────────────────────────────────────────────────

resource "oci_functions_function" "blog_frontend" {
  application_id = oci_functions_application.blog_application.id
  display_name   = local.frontend_func_name
  image          = var.frontend_image
  memory_in_mbs  = "256"

  config = {
    "BUCKET_NAME" = local.production_bucket_name
    "NAMESPACE"   = data.oci_objectstorage_namespace.ns.namespace
  }

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_functions_function" "blog_api" {
  application_id = oci_functions_application.blog_application.id
  display_name   = local.api_function_name
  image          = var.backend_image
  memory_in_mbs  = "512"

  config = {
    "JWT_SECRET"        = var.jwt_secret
    "NOSQL_TABLE_USERS" = oci_nosql_table.blog_users.name
    "NOSQL_TABLE_POSTS" = oci_nosql_table.blog_posts.name
    "BUCKET_PRODUCTION" = local.production_bucket_name
    "BUCKET_DEV"        = local.dev_bucket_name
    "NAMESPACE"         = data.oci_objectstorage_namespace.ns.namespace
    "COMPARTMENT_OCID"  = local.compartment_id
  }

  freeform_tags = {
    "OCIGOAT"   = "Module-1"
    "misconfig" = "hardcoded JWT secret in env var"
  }
}

# ─── API Gateway ─────────────────────────────────────────────────────────────

resource "oci_apigateway_gateway" "blog_gateway" {
  compartment_id = local.compartment_id
  display_name   = "${var.prefix}-blog-gateway"
  endpoint_type  = "PUBLIC"
  subnet_id      = oci_core_subnet.OCIGOAT_regional_subnet.id

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

resource "oci_apigateway_deployment" "blog_api_deployment" {
  compartment_id = local.compartment_id
  gateway_id     = oci_apigateway_gateway.blog_gateway.id
  display_name   = "${var.prefix}-blog-api-deployment"
  path_prefix    = "/"

  specification {
    logging_policies {
      access_log {
        is_enabled = true
      }
      execution_log {
        is_enabled = true
        log_level  = "INFO"
      }
    }

    dynamic "routes" {
      for_each = {
        react = {
          path    = "/react"
          methods = ["GET"]
          backend = oci_functions_function.blog_frontend.id
        }
        react_assets = {
          path    = "/react/{path*}"
          methods = ["GET"]
          backend = oci_functions_function.blog_frontend.id
        }
        xss = {
          path    = "/xss"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        login = {
          path    = "/login"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        register = {
          path    = "/register"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        verify = {
          path    = "/verify"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        dump = {
          path    = "/dump"
          methods = ["GET"]
          backend = oci_functions_function.blog_api.id
        }
        list_posts = {
          path    = "/list-posts"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        save_post = {
          path    = "/save-post"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        save_content = {
          path    = "/save-content"
          methods = ["GET"]
          backend = oci_functions_function.blog_api.id
        }
        search_author = {
          path    = "/search-author"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        reset_password = {
          path    = "/reset-password"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        change_password = {
          path    = "/change-password"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        change_profile = {
          path    = "/change-profile"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        get_users = {
          path    = "/get-users"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        user_details_modal = {
          path    = "/user-details-modal"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        ban_user = {
          path    = "/ban-user"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        unban_user = {
          path    = "/unban-user"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        delete_user = {
          path    = "/delete-user"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        change_auth = {
          path    = "/change-auth"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        get_dashboard = {
          path    = "/get-dashboard"
          methods = ["GET"]
          backend = oci_functions_function.blog_api.id
        }
        ssrf = {
          path    = "/ssrf"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
        par = {
          path    = "/par"
          methods = ["GET"]
          backend = oci_functions_function.blog_api.id
        }
        modify_post_status = {
          path    = "/modify-post-status"
          methods = ["POST"]
          backend = oci_functions_function.blog_api.id
        }
      }

      content {
        path    = routes.value.path
        methods = routes.value.methods

        backend {
          type        = "ORACLE_FUNCTIONS_BACKEND"
          function_id = routes.value.backend
        }

        request_policies {
          cors {
            allowed_origins    = ["*"]
            allowed_methods    = ["GET", "POST", "PUT", "DELETE", "OPTIONS", "PATCH"]
            allowed_headers    = ["*"]
            exposed_headers    = ["*"]
            max_age_in_seconds = 3600
          }
        }
      }
    }
  }

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}

# ─── Compute Instance ────────────────────────────────────────────────────────

resource "oci_core_instance" "OCIGOAT_DEV_INSTANCE" {
  compartment_id      = local.compartment_id
  availability_domain = data.oci_identity_availability_domain.ad.name
  display_name        = "${var.prefix}-dev-instance"
  shape               = var.instance_shape

  source_details {
    source_type             = "image"
    source_id               = local.image_id
    boot_volume_size_in_gbs = "50"
  }

  shape_config {
    ocpus         = 1
    memory_in_gbs = 1
  }

  create_vnic_details {
    subnet_id              = oci_core_subnet.OCIGOAT_regional_subnet.id
    assign_public_ip       = true
    assign_ipv6ip          = false
    nsg_ids                = []
    skip_source_dest_check = false
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data = base64encode(<<-CLOUDINIT
      #!/bin/bash
      set -e

      echo "=== OCIGOAT Dev Instance Cloud-Init ==="

      # Install OCI CLI
      yum install -y python3-pip
      pip3 install oci-cli

      # Configure OCI CLI with instance principal auth
      mkdir -p /home/opc/.oci
      cat > /home/opc/.oci/config <<'OCI_CONFIG'
      [DEFAULT]
      auth = instance_principal
      region = ${var.region}
      OCI_CONFIG

      chown -R opc:opc /home/opc/.oci

      # Install Python HTTP server deps
      pip3 install flask

      # Create a simple status server
      cat > /home/opc/server.py <<'PYEOF'
      from http.server import HTTPServer, SimpleHTTPRequestHandler
      import json

      class Handler(SimpleHTTPRequestHandler):
          def do_GET(self):
              if self.path == '/':
                  self.send_response(200)
                  self.send_header('Content-Type', 'application/json')
                  self.end_headers()
                  self.wfile.write(json.dumps({
                      "service": "ocigoat-dev",
                      "status": "running",
                      "note": "This instance has instance-principal auth with over-privileged dynamic group"
                  }).encode())
              else:
                  super().do_GET()

      if __name__ == '__main__':
          HTTPServer(('0.0.0.0', 8080), Handler).serve_forever()
      PYEOF

      chown opc:opc /home/opc/server.py

      # Start the server
      systemctl disable firewalld || true
      systemctl stop firewalld || true

      sudo -u opc nohup python3 /home/opc/server.py > /home/opc/server.log 2>&1 &

      echo "=== OCIGOAT Dev Instance Ready ==="
    CLOUDINIT
    )
  }

  freeform_tags = {
    "OCIGOAT" = "Module-1"
  }
}
