# MS Foundry: Architektur und Entscheidungen

Stand: 2027-01-01

## Ziel

Kostengünstige, sichere Bereitstellung eines Microsoft-Foundry-Backends (Azure AI Foundry) mit einem schlanken öffentlichen Endpoint. Das Deployment erfolgt vorerst manuell aus der Azure Cloud Shell, ohne Runner-VM.

## Objektnamen

**Region:** `swedencentral`. Function App und integriertes VNet liegen in derselben Region.

**Schreibweisen:** `cs`, `mf` und `fdy` sind unterschiedliche Kürzel und werden nicht automatisch vereinheitlicht. Die Workload-RG heißt ausschließlich `pj-mf-p-rg`.

### Vorhanden oder bereits angewendet

| Objekt | Name | Resource Group / Bemerkung |
|---|---|---|
| Central-Services-RG | `pj-cs-p-rg` | Vorhanden |
| Workload-RG | `pj-mf-p-rg` | Vorhanden |
| Terraform State Storage | `pjcspsacc` | Container `tfstate` vorhanden, Hierarchical Namespace deaktiviert |
| Key Vault | `pj-cs-p-kv` | Gemeinsame Nutzung für Central Services und MS Foundry |
| Log Analytics | `m42demo-logs` | RG `demo-monitoring` |
| Shared VNet | `pj-cs-p-vnet` | Durch Terraform angewendet |
| Runner-Subnet | `pj-cs-p-runner-snet` | Durch Terraform angewendet, noch ohne VM |
| Functions-Subnet | `pj-cs-p-func-snet` | Durch Terraform angewendet, an `Microsoft.App/environments` delegiert |
| Private-Endpoint-Subnet | `pj-cs-p-pe-snet` | Durch Terraform angewendet |

### Für die Workload geplant

| Objekt | Name | Resource Group / Bemerkung |
|---|---|---|
| Shared Storage | `pjmfpstacc` | `pj-mf-p-rg`, für Function und späteres Foundry |
| Deployment-Container | `mf-func-deploy` | Privat, für Flex Consumption |
| Function App | `pj-mf-p-func` | `pj-mf-p-rg`, Python 3.13 auf Linux, Flex Consumption |
| Function Plan | `pj-mf-p-func-plan` | `FC1` |
| Application Insights | `pj-mf-p-appi` | `pj-mf-p-rg`, workspace-basiert mit `m42demo-logs` |
| Function-Host-Identity | `pj-mf-p-func-id` | Storage und Function-Host |
| Easy-Auth-Identity | `pj-mf-p-auth-id` | Separate Identity nur für Easy Auth |
| Entra-App-Registration | `pj-mf-p-func-auth` | Ohne Client Secret, mit Federated Identity Credential |
| Microsoft Foundry | `pj-cs-p-fdy` | `pj-mf-p-rg`, in diesem Workload-Schritt nicht erstellt |

### Private Endpoints in der Workload-Konfiguration

| Objekt | Name |
|---|---|
| State-Storage, Blob | `pj-cs-p-tfstate-pe` |
| Shared Storage, Blob | `pj-cs-p-mfst-pe-blob` |
| Shared Storage, Queue | `pj-cs-p-mfst-pe-queue` |
| Shared Storage, Table | `pj-cs-p-mfst-pe-table` |
| Shared Storage, File | `pj-cs-p-mfst-pe-file` |
| Key Vault | `pj-cs-p-kv-pe` |
| Function App | `pj-cs-p-func-pe` |
| Foundry, später | `pj-cs-p-fdy-pe` |

### Zurückgestellt

| Objekt | Name | Status |
|---|---|---|
| Runner-VM | `pj-cs-p-tf-vm` | Nicht erstellt, Cloud Shell wird vorerst verwendet |
| Runner-Public-IP | `pj-cs-p-tf-pip` | Nicht erstellt |
| Runner-NIC | `pj-cs-p-tf-nic` | Nicht erstellt |
| Deployment-Identität für einen Runner | `pj-cs-p-tf-id` | Nicht erstellt |

## IP-Bereiche: angewendet

| Objekt | CIDR | Nutzbare Adressen | Bemerkung |
|---|---|---:|---|
| Shared VNet | `10.42.0.0/16` | nicht anwendbar | Projektbezogener Bereich mit Reserve |
| `pj-cs-p-runner-snet` | `10.42.10.0/26` | 59 | Spätere Runner |
| `pj-cs-p-func-snet` | `10.42.20.0/26` | 59 | Flex Consumption und zusätzliche Function Apps |
| `pj-cs-p-pe-snet` | `10.42.30.0/26` | 59 | Storage, Key Vault, Function, Foundry und State |
| Reserve | `10.42.40.0/24` | 251 | Noch nicht als Subnet angelegt |

Azure reserviert fünf Adressen pro Subnet. Die Überschneidungsprüfung gegen weitere Azure-, VPN-, ExpressRoute- und On-Premises-Netze bleibt eine betriebliche Voraussetzung.

Für Flex Consumption nennt Microsoft `/27` als Mindestgröße für eine einzelne App und `/26` für mehrere Apps oder hohe Skalierung. Gewählt wurde `/26`, weil die Adressreserve keine zusätzlichen Kosten verursacht. ([Microsoft Learn: Subnet Sizing](https://learn.microsoft.com/en-us/azure/azure-functions/flex-consumption-how-to#subnet-sizing-and-requirements))

## Function Runtime: festgelegt

**Python 3.13 auf Linux mit Flex Consumption.** Die erste Function ist ein kleiner HTTP-Endpunkt hinter Entra ID. Python passt zur geplanten Nutzung des Python Foundry SDK.

Die Runtime-Verfügbarkeit in `swedencentral` muss vor dem Apply mit `az functionapp list-flexconsumption-runtimes` bestätigt werden. ([Microsoft Learn: Supported Languages](https://learn.microsoft.com/en-us/azure/azure-functions/supported-languages))

## Gemeinsamer Key Vault und Shared Storage

Der vorhandene `pj-cs-p-kv` wird für beide Bereiche verwendet. Die logische Trennung erfolgt über RBAC und Secret-Präfixe wie `cs-` und `mf-`.

Der neue Storage `pjmfpstacc` soll ebenfalls von Function und Foundry gemeinsam genutzt werden. Container und RBAC bieten dabei nur eine logische Trennung. Die Function-Host-Identity benötigt accountweite Storage-Rollen und kann grundsätzlich auch spätere Foundry-Daten lesen. Für eine harte Sicherheits- oder Mandantentrennung wäre ein separater Storage Account erforderlich.

## Architektur-Überblick

![MS-Foundry-Architektur](./architecture.svg)

[SVG in voller Größe öffnen](./architecture.svg)

Die Darstellung trennt externe Systeme, das Kunden-VNet und die außerhalb des VNet liegenden PaaS-Dienste. Private Endpoints und Private DNS liegen im Kunden-VNet. Das Foundry Managed VNet ist separat als Microsoft-managed markiert.

## Terraform-Stand

- [Shared VNet](./infra/vnet/README.md): am **2027-01-01** angewendet. Vier Ressourcen erstellt, anschließender Plan mit `No changes`.
- [NSG-Baseline](./infra/nsg/README.md): im Repository angelegt. Ein Plan mit vier neuen Ressourcen wurde positiv bewertet, ein Apply-Ergebnis ist noch nicht bestätigt. Vor der Workload erneut planen.
- [Workload](./infra/workload/README.md): neu angelegt für Shared Storage, Python-Function, Entra ID, VNet-Integration, sieben Private Endpoints und Private DNS. Noch nicht angewendet. `terraform validate` und `plan` müssen in der Cloud Shell erfolgen.
- Die Workload erstellt **keine Foundry-Ressource und keine Runner-VM**. Der Function-Beispielcode wird nach dem Infrastruktur-Apply separat als ZIP deployed.

State Keys:

- `ms-foundry/vnet.tfstate`
- `ms-foundry/nsg.tfstate`
- `ms-foundry/workload.tfstate`

Alle States liegen in `pjcspsacc`, Container `tfstate`, mit Entra ID und nativem Locking.

## Entscheidungen

### 1. Endpoint: Azure Functions statt APIM

- **Gewählt:** Azure Functions Flex Consumption als Gateway/BFF vor dem Foundry-Backend.
- **Begründung:** nutzungsbasiert sehr günstig, Entra-ID-Authentifizierung integriert, für genau ein Backend ausreichend schlank.
- **Warum nicht APIM:** APIM Consumption unterstützt keine VNet-Integration oder Private Endpoints. APIM mit VNet ist für die Cheap-Variante zu teuer.
- **Nachrüstoption:** APIM erst bei mehreren Backends, zentralen Quotas, Rate-Limits oder Request-Transformationen.

### 2. Netzwerksicherheit

Zielbild:

- Foundry, Storage und Key Vault werden über Private Endpoints und Private DNS angebunden.
- Die Function erhält VNet-Integration für ausgehenden Traffic und einen eigenen Private Endpoint für privaten eingehenden Traffic.
- Der öffentliche Function-Eingang bleibt nur mit obligatorischer Entra-ID-Authentifizierung und optional späterer IP-Allowlist vorgesehen.
- Managed Identities ersetzen Secrets und Storage-Schlüssel im Code.

Übergang im Workload-Stack:

- Der neue Storage startet mit `publicNetworkAccess = "Enabled"`, aber `defaultAction = "Deny"`, `bypass = "AzureServices"` und ohne anonymen Zugriff. Shared Key ist deaktiviert.
- Optionale Cloud-Shell-IPs werden als `/32` eingetragen. Standardmäßig ist die Liste leer.
- Die vorhandenen Netzwerkregeln von `pjcspsacc` und `pj-cs-p-kv` werden nicht verändert.
- Die Function bleibt zunächst öffentlich erreichbar, verlangt aber Easy Auth.
- Das endgültige Deaktivieren öffentlicher Netzwerkpfade erfolgt erst in einem separaten Schritt nach erfolgreichen Deployment- und Funktionstests.

### 3. Ressourcen

**Minimal-Set:**

- Resource Groups
- Microsoft Foundry und AI Services
- Shared Storage und Key Vault
- VNet mit getrennten Subnets für Runner, Functions-Integration und Private Endpoints
- Separater Terraform-State-Storage
- NSGs und Private DNS Zones
- Azure Functions Flex Consumption mit VNet-Integration
- Log Analytics und Application Insights
- User-Assigned Managed Identities
- Azure Budgets und Cost Alerts

**Bewusst später oder optional:**

- Self-hosted Runner-VM, Public IP und Bastion
- Azure AI Search für RAG
- Container Registry für eigene Images
- Defender for Cloud
- Azure Firewall bei FQDN-Filterung oder zentraler Egress-Kontrolle
- NAT Gateway
- APIM

### 4. Outbound und Egress

**Azure Functions:**

- Ausgehender Traffic zu Foundry, Storage und Key Vault soll über VNet-Integration, Private DNS und Private Endpoints laufen.
- Die Functions-NSG enthält vorerst keine eigene Deny-Regel. Externe Abhängigkeiten wie Entra ID, Monitoring und Deployment müssen zuerst inventarisiert werden.
- Flex Consumption benötigt kein `vnetRouteAllEnabled`. Öffentliche Ziele nutzen ohne eigene Routen weiterhin plattformseitige Ausgangsadressen.

**Microsoft Foundry:**

- Start mit **Allow Only Approved Outbound** im Managed VNet.
- Freigaben zunächst über Service Tags und Managed Private Endpoints.
- Keine FQDN-Outbound-Regeln, damit initial keine managed Azure Firewall und keine Firewall-Grundkosten eingeplant sind.
- Private Link und Datenübertragung können trotzdem Kosten verursachen.
- Benötigte Service Tags und FQDNs müssen vor dem Foundry-Deployment validiert werden. FQDN-Regeln würden eine kostenpflichtige managed Azure Firewall auslösen.

### 5. Terraform-Deployment: aktuell Cloud Shell

- Manuelle Deployments über Azure Cloud Shell mit Entra ID, aktuell ohne Runner-VM.
- Kein Bastion, kein NAT Gateway und keine Firewall.
- Die Cloud Shell benötigt Netzwerkzugriff auf ARM und den State-Storage. Temporäre IP-Freigaben werden nach den Deployment-Arbeiten wieder entfernt.
- Verwendet werden AzureRM, AzAPI und AzureAD. AzAPI verhindert bei der Function die unerwünschte Injektion eines unpräfixierten `AzureWebJobsStorage`-Connection-Strings.
- Später bei Bedarf Umstellung auf GitHub Actions mit OIDC oder einen self-hosted Runner mit Managed Identity.

## Offene Punkte und nächste Schritte

1. NSG-Plan erneut prüfen und das noch nicht bestätigte Apply gegebenenfalls nachholen.
2. Storage-Namen, Function-Namen und Python-3.13-Verfügbarkeit prüfen.
3. Workload mit `terraform init`, `fmt`, `validate` und `plan` validieren, Plan prüfen und erst danach applyen.
4. Beispielcode als ZIP deployen und `GET /api/whoami` mit und ohne Entra-ID-Anmeldung testen.
5. Sieben Private Endpoints und die laufenden Kosten im Plan und in der Azure-Preisliste prüfen.
6. Benötigte Service Tags und FQDNs für das konkrete Foundry-/Agent-Setup dokumentieren.
7. Externe Internet-Abhängigkeiten der Function inventarisieren und danach die Functions-Outbound-Matrix festlegen.
8. Öffentliche Netzwerkpfade nach erfolgreichen Tests separat deaktivieren.
9. IP-Allowlist für Functions entscheiden und Schwellenwerte für Budgets/Cost Alerts definieren.
10. Später Terraform-Pipeline mit GitHub Actions, OIDC oder Managed Identity und privatem State umsetzen.
