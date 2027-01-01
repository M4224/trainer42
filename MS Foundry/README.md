# MS Foundry – Architektur & Entscheidungen

Stand: 2027-01-01

## Ziel
Kostengünstige, sichere Bereitstellung eines Microsoft-Foundry-Backends (Azure AI Foundry) mit einem schlanken, öffentlichen Endpoint.

## Architektur-Überblick

```text
Internet
   | HTTPS
   v
[Azure Functions – Flex Consumption]  <- einzige öffentliche Komponente
   | Entra-ID-Auth (Easy Auth), optional IP-Allowlist
   | VNet-Integration -> Subnet "functions-integration"
   v
VNet
 +-- Subnet "functions-integration" (delegiert für Functions)
 +-- Subnet "private-endpoints"
 |     +-- Private Endpoint -> Microsoft Foundry / AI Services
 |     +-- Private Endpoint -> Storage Account
 |     +-- Private Endpoint -> Key Vault
 +-- Private DNS Zones (privatelink...)
 +-- NSGs für Functions-Integration und Private Endpoints

Foundry Outbound:
 - Managed VNet: Allow Only Approved Outbound
 - Start mit Service Tags und Managed Private Endpoints
 - Keine FQDN-Outbound-Regeln und daher keine Firewall eingeplant

Querschnitt:
 - Monitoring: Log Analytics + Application Insights
 - Identity:   User-Assigned Managed Identity (keine Keys im Code)
 - Kosten:     Azure Budgets + Cost Alerts
```

## Entscheidungen

### 1. Endpoint: Azure Functions statt APIM
- **Gewählt:** Azure Functions (Flex Consumption) als Gateway/BFF vor dem Foundry-Backend.
- **Begründung:** nutzungsbasiert sehr günstig, Entra-ID-Authentifizierung integriert, für genau ein Backend ausreichend schlank.
- **Warum nicht APIM:** APIM Consumption unterstützt keine VNet-Integration/Private Endpoints und passt damit nicht zum Sicherheitskonzept. APIM mit VNet ist für die Cheap-Variante zu teuer.
- **Nachrüst-Option:** APIM erst, wenn mehrere Backends, zentrale Quotas/Rate-Limits oder Request-Transformationen benötigt werden.

### 2. Netzwerksicherheit
- Foundry ist PaaS und wird über **Private Endpoints + Managed VNet** angebunden; öffentlicher Netzwerkzugriff wird deaktiviert.
- **Storage Account** und **Key Vault** ebenfalls nur über Private Endpoints erreichbar, Public Access aus.
- **Einzige öffentliche Komponente:** Azure Functions mit obligatorischer **Entra-ID-Authentifizierung**, optional **IP-Allowlist**.
- Functions erhält **VNet-Integration in ein eigenes, delegiertes Subnet**. Private Endpoints liegen in einem separaten Subnet.
- Durchgängig **Managed Identity**; Secrets ausschließlich im Key Vault, keine Schlüssel im Code.

### 3. Ressourcen
**Pflicht (Minimal-Set):**
- Resource Group
- Microsoft Foundry + AI Services
- Storage Account (privat)
- Key Vault (privat)
- VNet mit getrennten Subnets für Functions-Integration und Private Endpoints
- NSGs und Private DNS Zones
- Azure Functions (Flex Consumption) mit VNet-Integration
- Log Analytics Workspace + Application Insights
- User-Assigned Managed Identity
- Azure Budgets + Cost Alerts

**Bewusst nicht enthalten (später optional):**
- Azure AI Search (für RAG)
- Container Registry (eigene Images)
- Defender for Cloud
- Azure Firewall (nur wenn FQDN-Filterung oder zentrale Egress-Kontrolle erforderlich wird)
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

## Offene Punkte / nächste Schritte
- Benötigte Service Tags und FQDNs für das konkrete Foundry-/Agent-Setup dokumentieren und testen
- Externe Internet-Abhängigkeiten der Function inventarisieren
- IP-Allowlist für Functions: ja/nein und welche CIDRs?
- Region und Redundanz (LRS/ZRS) festlegen
- Subnet-Größen und Delegierung für Functions festlegen
- Deployment als IaC (Bicep/Terraform) für Reproduzierbarkeit
- Schwellenwerte für Budgets/Cost Alerts definieren
