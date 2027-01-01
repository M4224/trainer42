# Workload Terraform

Stand: 2027-01-01. Dieser Stack ist angelegt, aber noch nicht auf Azure angewendet.

Er erstellt den Shared Storage, die Python-Function inklusive Entra ID und die Private-Endpoints-/DNS-Anbindung. Das Deployment erfolgt vorerst manuell aus der Azure Cloud Shell. Eine Runner-VM ist nicht erforderlich.

## Enthalten

- Storage Account `pjmfpstacc` in `pj-mf-p-rg`, StorageV2, Standard LRS, ohne Hierarchical Namespace
- Privater Container `mf-func-deploy` fuer Flex-Consumption-Deployment-Pakete
- Function App `pj-mf-p-func`, Plan `pj-mf-p-func-plan`, Linux, `FC1`, Python 3.13
- Application Insights `pj-mf-p-appi`, workspace-basiert mit `m42demo-logs` in `demo-monitoring`
- Zwei getrennte User-Assigned Identities:
  - `pj-mf-p-func-id` fuer Function-Host und Storage
  - `pj-mf-p-auth-id` ausschliesslich fuer Easy Auth
- Entra-App-Registration `pj-mf-p-func-auth` ohne Client Secret, mit Federated Identity Credential fuer die Auth-Identity
- Easy Auth mit obligatorischer Entra-ID-Anmeldung und Redirect URI `https://pj-mf-p-func.azurewebsites.net/.auth/login/aad/callback`
- VNet-Integration der Function ueber `pj-cs-p-func-snet` fuer ausgehenden Traffic
- Sieben Private Endpoints in `pj-cs-p-rg` und `pj-cs-p-pe-snet`:

| Private Endpoint | Ziel | Subresource |
|---|---|---|
| `pj-cs-p-tfstate-pe` | `pjcspsacc` | `blob` |
| `pj-cs-p-mfst-pe-blob` | `pjmfpstacc` | `blob` |
| `pj-cs-p-mfst-pe-queue` | `pjmfpstacc` | `queue` |
| `pj-cs-p-mfst-pe-table` | `pjmfpstacc` | `table` |
| `pj-cs-p-mfst-pe-file` | `pjmfpstacc` | `file` |
| `pj-cs-p-kv-pe` | `pj-cs-p-kv` | `vault` |
| `pj-cs-p-func-pe` | `pj-mf-p-func` | `sites` |

- Sechs Private DNS Zones mit Link auf `pj-cs-p-vnet`: Blob, Queue, Table, File, Key Vault und Azure Websites
- Beispielcode unter `function-src` fuer `GET /api/whoami`

Die Function wird erst nach den Storage-/Key-Vault-Endpoints erstellt. Ihr eigener Private Endpoint folgt danach. So wird ein Dependency-Zyklus vermieden.

## Bewusst nicht enthalten

- Keine Foundry-Ressource und keine Runner-VM
- Kein automatischer Code-Deployment-Schritt in Terraform
- Keine Aenderung der vorhandenen Netzwerkregeln von `pjcspsacc` oder `pj-cs-p-kv`
- Keine Private-Endpoint-NSG und keine Aenderung an `privateEndpointNetworkPolicies`
- Keine Firewall, kein NAT Gateway, kein Bastion und keine IP-Allowlist fuer die Function

## Netzwerkuebergang und Kosten

Der neue Storage startet mit `publicNetworkAccess = "Enabled"`, aber `defaultAction = "Deny"`, `bypass = "AzureServices"` und ohne anonyme Freigabe. Shared Key und anonymer Blob-Zugriff sind deaktiviert. Optionale Cloud-Shell-IPs koennen ueber `cloud_shell_ip_rules` als `/32` eingetragen werden. Standardmaessig ist die Liste leer.

Die Function bleibt zunaechst oeffentlich erreichbar, verlangt aber Easy Auth. Zusaetzlich erhalten Storage, Key Vault, State-Storage und Function private Eingaenge. Das Deaktivieren oeffentlicher Netzwerkpfade erfolgt in einem spaeteren, separat geprueften Schritt, damit Cloud-Shell-Deployments nicht gleichzeitig abgeschnitten werden.

**Kostenhinweis:** Sieben Private Endpoints verursachen laufende Kosten. Hinzu kommen gegebenenfalls Kosten fuer Datenuebertragung und Private DNS. Vor `apply` den Plan und die aktuelle Azure-Preisliste pruefen.

## Gemeinsamer Storage fuer Function und Foundry

Function und spaeteres Foundry sollen `pjmfpstacc` gemeinsam verwenden. Container, Secret-Präfixe und RBAC bieten nur eine logische Trennung. Die Function-Host-Identity besitzt accountweite Rollen, unter anderem `Storage Blob Data Owner`, und kann daher grundsätzlich auch spaetere Foundry-Daten lesen. Das ist eine Kostenoptimierung, keine starke Sicherheitsgrenze. Fuer eine harte Mandantentrennung waere ein separater Storage Account erforderlich.

## Voraussetzungen

1. `infra/vnet` ist angewendet und der State `ms-foundry/vnet.tfstate` ist lesbar.
2. Die NSG-Baseline aus `infra/nsg` wurde geprueft und gegebenenfalls angewendet. Vor dem Workload-Deployment dort zuerst erneut `terraform plan` ausfuehren.
3. Die Namen sind verfuegbar und die Zielressourcen existieren noch nicht:

```bash
az storage account check-name --name pjmfpstacc --query nameAvailable -o tsv
az functionapp show -g pj-mf-p-rg -n pj-mf-p-func
```

Die erste Abfrage muss `true` liefern. Die zweite soll „nicht gefunden“ melden. Falls eine Ressource bereits existiert, nicht einfach applyen, sondern Import oder eine neue Namensvergabe planen.

4. Python 3.13 wird in der Region angeboten:

```bash
az functionapp list-flexconsumption-runtimes \
  --location swedencentral --runtime python -o table
```

5. Die Resource Provider sind registriert: `Microsoft.Network`, `Microsoft.App`, `Microsoft.Web`, `Microsoft.Storage` und `Microsoft.Insights`.
6. Die ausfuehrende Identitaet darf Ressourcen anlegen, RBAC-Rollen zuweisen und die Entra-App-Registration samt Federated Identity Credential verwalten. Fuer den vorhandenen Workspace in einer anderen Resource Group wird ausserdem `Microsoft.OperationalInsights/workspaces/sharedKeys/action` benoetigt.
7. Die Cloud Shell erreicht ARM, den State-Storage und den VNet-State ueber Entra ID.

## Terraform ausfuehren

```bash
cd ~/trainer42
git pull
cd "$HOME/trainer42/MS Foundry/infra/workload"

terraform init
terraform fmt
terraform fmt -check
terraform validate
terraform plan -out=workload.tfplan
```

Den kompletten Plan pruefen. Insbesondere duerfen keine unerwarteten Aenderungen am bestehenden State-Storage, Key Vault, VNet oder an den NSGs erscheinen. Erst danach:

```bash
terraform apply workload.tfplan
terraform plan
```

Der abschliessende Plan soll `No changes` melden. Der State Key lautet `ms-foundry/workload.tfstate`.

## Beispielcode deployen

Nach dem erfolgreichen Apply:

```bash
cd "$HOME/trainer42/MS Foundry/infra/workload/function-src"
zip -r ../function-app.zip .

az functionapp deployment source config-zip \
  --resource-group pj-mf-p-rg \
  --name pj-mf-p-func \
  --src ../function-app.zip \
  --build-remote true \
  --timeout 600
```

Anschliessend `terraform output function_test_url` ausfuehren und die URL im Browser oeffnen. Nach der Entra-ID-Anmeldung erwartet der Test eine JSON-Antwort mit dem angemeldeten Principal. Die Route ist im Functions-Code auf `ANONYMOUS` gesetzt, weil die Absicherung zentral durch Easy Auth erfolgt und nicht doppelt ueber Functions-Keys.

## Quellen

- [Flex Consumption und VNet-Integration](https://learn.microsoft.com/en-us/azure/azure-functions/flex-consumption-how-to)
- [Functions Networking](https://learn.microsoft.com/en-us/azure/azure-functions/functions-networking-options)
- [Storage und identitätsbasierte Verbindungen](https://learn.microsoft.com/en-us/azure/azure-functions/storage-considerations)
- [Easy Auth mit Managed Identity](https://learn.microsoft.com/en-us/azure/app-service/configure-authentication-provider-aad)
- [AuthsettingsV2 ARM-Schema](https://learn.microsoft.com/en-us/azure/templates/microsoft.web/2022-09-01/sites/config-authsettingsv2)
