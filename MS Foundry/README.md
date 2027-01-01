# MS Foundry – Architektur & Entscheidungen

Stand: 2027-01-01

## Ziel
Kostengünstige, sichere Bereitstellung eines Microsoft-Foundry-Backends (Azure AI Foundry) mit einem schlanken, öffentlichen Endpoint.

## Objektnamen

**Region:** Alle Ressourcen werden in **swedencentral** erstellt. Das erfüllt auch die Anforderung, dass Function App und integriertes VNet in derselben Region liegen.

**Schreibweisen:** Die folgenden Namen werden exakt wie festgelegt übernommen. `cs`, `mf` und `fdy` sind dabei unterschiedliche Kürzel und werden nicht automatisch vereinheitlicht.

### Festgelegt oder bereits vorhanden

| Objekt | Name | Resource Group / Bemerkung |
|---|---|---|
| Central-Services-RG | `pj-cs-p-rg` | Bereits angelegt |
| Terraform State Storage | `pjcspsacc` | Bereits angelegt; Container `tfstate` vorhanden; Hierarchical Namespace disabled |
| Key Vault | `pj-cs-p-kv` | Bereits angelegt; gemeinsame Nutzung für Central Services und MS Foundry, keine Vault-Trennung |
| Microsoft Foundry | `pj-cs-p-fdy` | RG `pj-mf-p-rg` |
| Azure Function App | `pj-mf-p-func` | RG `pj-mf-p-rg` |
| Runner-VM | `pj-cs-p-tf-vm` | Zurückgestellt; aktuell keine VM, Deployment über Cloud Shell |
| Runner-Public-IP | `pj-cs-p-tf-pip` | Zurückgestellt; nicht erstellt |
| Log Analytics | `m42demo-logs` | RG `demo-monitoring`; bereits angelegt |

### Akzeptierte Namen für Shared VNet und Subnets

| Objekt | Name |
|---|---|
| Shared VNet | `pj-cs-p-vnet` |
| Runner-Subnet | `pj-cs-p-runner-snet` |
| Functions-Integration-Subnet | `pj-cs-p-func-snet` |
| Private-Endpoint-Subnet | `pj-cs-p-pe-snet` |

### Akzeptierte Namen für die erste NSG-Baseline

| Objekt | Name |
|---|---|
| Runner-NSG | `pj-cs-p-tf-nsg` |
| Functions-NSG | `pj-cs-p-func-nsg` |
| Private-Endpoint-NSG | Noch nicht festgelegt |

### IP-Ranges: angewendet

| Objekt | CIDR | Nutzbare Adressen | Begründung |
|---|---|---:|---|
| Shared VNet | `10.42.0.0/16` | – | Projektbezogener, gut merkbarer Bereich mit Reserve |
| `pj-cs-p-runner-snet` | `10.42.10.0/26` | 59 | Großzügig für Runner-VM und spätere weitere Runner |
| `pj-cs-p-func-snet` | `10.42.20.0/26` | 59 | Reserve für Flex-Gateway-Pool und zusätzliche Function Apps |
| `pj-cs-p-pe-snet` | `10.42.30.0/26` | 59 | Reserve für Foundry, Storage, Key Vault, State und spätere Private Endpoints |
| Reserve für spätere Integration/Agents | `10.42.40.0/24` | 251 | Noch nicht als Subnet angelegt |

Azure reserviert pro Subnet fünf Adressen. Vor der Erstellung muss `10.42.0.0/16` gegen vorhandene Azure-VNets, VPN-/ExpressRoute-Netze und on-premises Netze auf Überschneidungen geprüft werden.

Für Flex Consumption nennt Microsoft `/27` als Mindestgröße für eine einzelne App und `/26` für mehrere Apps oder hohe Skalierung. Gewählt wird `/26`, weil Adressreserve hier keine zusätzlichen Kosten verursacht. ([Microsoft Learn: Subnet Sizing](https://learn.microsoft.com/en-us/azure/azure-functions/flex-consumption-how-to#subnet-sizing-and-requirements))

### Function Runtime – Vorschlag

**Empfehlung: Node.js 24 LTS auf Linux** für eine schlanke TypeScript-/HTTP-Gateway-Function mit Entra ID und ausgehenden HTTPS-Aufrufen zu Foundry.

- Node.js 22 wird für ein neues Produktions-Setup nicht mehr empfohlen, weil der Support in Azure Functions am **30.04.2027** endet.
- **Python 3.13 auf Linux** ist die Alternative, wenn die Function stark das Python Foundry SDK und Agent-Szenarien verwendet.
- Die endgültige Runtime sollte zusammen mit der ersten Function-Implementierung festgelegt werden.

([Microsoft Learn: Supported Languages](https://learn.microsoft.com/en-us/azure/azure-functions/supported-languages))

### Gemeinsamer Key Vault

Der vorhandene `pj-cs-p-kv` wird für beide Bereiche verwendet. Die logische Trennung erfolgt über **RBAC-Rollenzuweisungen** und eindeutige Secret-Präfixe wie `cs-` und `mf-`, nicht über separate Vaults.

### Weiter offene Namen und Vorschläge

- Runner-NIC: `pj-cs-p-tf-nic`
- Deployment-Identität: `pj-cs-p-tf-id`
- Application Insights: `pj-mf-p-appi` in `pj-mf-p-rg`, workspace-basiert mit `m42demo-logs`
- Foundry Private Endpoint: `pj-cs-p-fdy-pe`
- Key-Vault-Private-Endpoint: `pj-cs-p-kv-pe`
- Private-Endpoint-NSG: noch nicht festgelegt
- Namen für Function- und Foundry-Storage-Accounts sowie deren Private Endpoints sind noch festzulegen.

## Architektur-Überblick

![MS-Foundry-Architektur](./architecture.svg)

[SVG in voller Größe öffnen](./architecture.svg)

Die Darstellung trennt externe Systeme, das Kunden-VNet und die außerhalb des VNet liegenden PaaS-Dienste. Private Endpoints und Private DNS liegen im Kunden-VNet; das Foundry Managed VNet ist separat als Microsoft-managed markiert.

## Terraform-Stand

- [Terraform-Konfiguration fuer das Shared VNet](./infra/vnet/README.md) wurde am **2027-01-01** angewendet. Es wurden **4 Ressourcen** erstellt; ein anschließender `terraform plan` meldete **No changes**.
- Enthalten sind `pj-cs-p-vnet` und die drei Subnets inklusive Functions-Delegierung.
- [NSG-Baseline](./infra/nsg/README.md) ist im Repository angelegt, aber **noch nicht angewendet**. Sie enthält die Runner- und Functions-NSG inklusive Subnet-Zuordnungen.
- Die Runner-NSG denied eingehenden Traffic vollständig. Für Functions bleiben vorerst die Azure-Standardregeln aktiv, weil die externe Outbound-Matrix noch nicht final inventarisiert ist.
- Eine Private-Endpoint-NSG ist bewusst noch nicht enthalten. Vorher müssen die Private-Endpoint-Netzwerkrichtlinien und dienstspezifischen Portanforderungen festgelegt werden.
- Beide Konfigurationen erstellen **keine Runner-VM, Function App, Foundry-Ressource oder Private Endpoints**.

## Entscheidungen

### 1. Endpoint: Azure Functions statt APIM
- **Gewählt:** Azure Functions (Flex Consumption) als Gateway/BFF vor dem Foundry-Backend.
- **Begründung:** nutzungsbasiert sehr günstig, Entra-ID-Authentifizierung integriert, für genau ein Backend ausreichend schlank.
- **Warum nicht APIM:** APIM Consumption unterstützt keine VNet-Integration/Private Endpoints und passt damit nicht zum Sicherheitskonzept. APIM mit VNet ist für die Cheap-Variante zu teuer.
- **Nachrüst-Option:** APIM erst, wenn mehrere Backends, zentrale Quotas/Rate-Limits oder Request-Transformationen benötigt werden.

### 2. Netzwerksicherheit
- Foundry ist PaaS und wird über **Private Endpoints + Managed VNet** angebunden; öffentlicher Netzwerkzugriff wird deaktiviert.
- **Storage Account** und **Key Vault** ebenfalls nur über Private Endpoints erreichbar, Public Access aus.
- **Einzige öffentlich eingehend erreichbare Anwendungskomponente:** Azure Functions mit obligatorischer **Entra-ID-Authentifizierung**, optional **IP-Allowlist**.
- Ein späterer Runner soll eine öffentliche IP **ausschließlich für ausgehenden Traffic** erhalten; eingehender Traffic wird vollständig denied. Derzeit existiert keine Runner-VM.
- Functions soll die **VNet-Integration in ein eigenes, delegiertes Subnet** erhalten. Private Endpoints liegen in einem separaten Subnet.
- Durchgängig **Managed Identity**; Secrets ausschließlich im Key Vault, keine Schlüssel im Code.

### 3. Ressourcen
**Pflicht (Minimal-Set):**
- Resource Group
- Microsoft Foundry + AI Services
- Storage Account (privat)
- Key Vault (privat)
- VNet mit getrennten Subnets für Runner, Functions-Integration und Private Endpoints
- Separater Terraform-State-Storage (privat)
- NSGs und Private DNS Zones
- Azure Functions (Flex Consumption) mit VNet-Integration
- Log Analytics Workspace + Application Insights
- User-Assigned Managed Identity
- Azure Budgets + Cost Alerts

**Bewusst nicht enthalten (später optional):**
- Self-hosted Runner-VM und Public IP; aktuell Deployment über Azure Cloud Shell
- Azure AI Search (für RAG)
- Container Registry (eigene Images)
- Defender for Cloud
- Azure Firewall (nur wenn FQDN-Filterung oder zentrale Egress-Kontrolle erforderlich wird)
- Azure Bastion und NAT Gateway (initial nicht erforderlich)
- APIM (siehe Entscheidung 1)

### 4. Outbound und Egress
**Azure Functions:**
- Ausgehender Traffic zu Foundry, Storage und Key Vault läuft über VNet-Integration, Private DNS und Private Endpoints.
- NSGs erlauben nur die benötigten Verbindungen, insbesondere HTTPS/443 zu den Private Endpoints.
- Externe Internet-Ziele werden vor dem Deployment inventarisiert. Initial sind keine Firewall und kein NAT Gateway eingeplant.

**Microsoft Foundry:**
- Start mit **Allow Only Approved Outbound** im Managed VNet.
- Freigaben zunächst über **Service Tags und Managed Private Endpoints**.
- **Keine FQDN-Outbound-Regeln**, damit initial keine managed Azure Firewall und keine Firewall-Grundkosten eingeplant sind.
- Das Managed-VNet-Feature selbst ist kostenlos; **Private Link und Datenübertragung können weiterhin Kosten verursachen**.
- Vor dem Deployment müssen die tatsächlich benötigten Service Tags und FQDNs für das geplante Agent-Setup validiert werden. Falls FQDN-Regeln erforderlich sind, ist die Firewall-Entscheidung (Basic oder Standard) vorher erneut zu treffen.

### 5. Terraform-Deployment: aktuell Cloud Shell
- **Aktuell:** manuelle Deployments über **Azure Cloud Shell** mit Entra ID. Es wird keine Runner-VM benötigt.
- Initial **keine Runner-VM, keine Public IP, kein Bastion, kein NAT Gateway und keine Firewall**.
- Die Cloud Shell benötigt Netzwerkzugriff auf ARM und den State-Storage. Temporäre IP-Freigaben am Storage werden nach den Deployment-Arbeiten wieder entfernt.
- **Terraform State** liegt in `pjcspsacc`, Container `tfstate`, mit Entra ID und nativem Locking. Versioning und Soft Delete bleiben Anforderungen an den State-Storage.
- State Keys: `ms-foundry/vnet.tfstate` und `ms-foundry/nsg.tfstate`.
- **AzureRM plus AzAPI** für Foundry und neuere Network-Properties.
- Später bei Bedarf Umstellung auf GitHub Actions mit OIDC oder einen self-hosted Runner mit Managed Identity. Dann werden Runner-Outbound und NSG-Regeln gesondert getestet.

## Offene Punkte / nächste Schritte
- Benötigte Service Tags und FQDNs für das konkrete Foundry-/Agent-Setup dokumentieren und testen
- Externe Internet-Abhängigkeiten der Function inventarisieren
- IP-Allowlist für Functions: ja/nein und welche CIDRs?
- Region und Redundanz (LRS/ZRS) festlegen
- Terraform-Pipeline mit GitHub Actions, OIDC oder Managed Identity und privatem State umsetzen
- NSG-Baseline deployen und anschließend die Functions-Outbound-Matrix festlegen
- Private-Endpoint-Netzwerkrichtlinien und dienstspezifische Portanforderungen festlegen
- Schwellenwerte für Budgets/Cost Alerts definieren
