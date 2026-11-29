# Restart an existing lab

Keep the original Terraform state and original variable values. Inspect `terraform state list` in the module directory. Run `terraform plan` and investigate unexpected replacements before applying anything. Rebuild and push your own images only when intentionally updating application code. For Module 1, rebuild static assets and run the seeder using the current Terraform output table names. Module 2 seeds an empty database once; app restarts preserve existing rows.

Follow [setup](../docs/SETUP.md). Never use someone else's account identifiers or create a second range just to recover missing state.
