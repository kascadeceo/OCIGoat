# Range lifecycle

Deploy and destroy only an isolated lab, using the module setup guides. `scripts/deploy.sh module-1` and `scripts/deploy.sh module-2` show a plan and require typed confirmation. Their destroy counterparts use the same directory and state. Preserve Terraform state privately. Never share `.tfstate`, plan files, kubeconfig, or cloud outputs.

See [setup](../docs/SETUP.md) and [safety and cleanup](../docs/SAFETY.md). Operators must review teardown plans and verify resources in every region they used afterward.
