location                       = "swedencentral"
workload_resource_group_name   = "pj-mf-p-rg"
network_resource_group_name    = "pj-cs-p-rg"
storage_account_name           = "pjmfpstacc"
deployment_container_name      = "mf-func-deploy"
function_app_name              = "pj-mf-p-func"
function_plan_name             = "pj-mf-p-func-plan"
app_insights_name              = "pj-mf-p-appi"
host_identity_name             = "pj-mf-p-func-id"
auth_identity_name             = "pj-mf-p-auth-id"
entra_app_name                 = "pj-mf-p-func-auth"
runtime_name                   = "python"
runtime_version                = "3.13"
maximum_instance_count         = 10

# Optional: aktuelle oeffentliche Cloud-Shell-IP als /32 eintragen, wenn ein
# direkter Datenzugriff auf den neuen Storage aus der Cloud Shell benoetigt wird.
# Beispiel: cloud_shell_ip_rules = ["203.0.113.10/32"]
cloud_shell_ip_rules = []
