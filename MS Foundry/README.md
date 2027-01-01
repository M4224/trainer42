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
   | VNet-Integration -> Subnet "private-endpoints"
   v
VNet
 +-- Private Endpoint -> Microsoft Foundry / AI Services (Public Access: aus)
 +-- Private Endpoint -> Storage Account          (Public Access: aus)
 +-- Private Endpoint -> Key Vault                (Public Access: aus)
 +-- Private DNS Zones (privatelink...)

Querschnitt:
 - Monitoring: Log Analytics + Application Insights
 - Identity:   User-Assigned Managed Identity (keine Keys im Code)
 - Kosten:     Azure Budgets + Cost Alerts
```

## Entscheidungen

### 1. Endpoint: Azure Functions statt APIM
- **Gewählt:** Azure Functions (Flex Consumption) als Gateway/BFF vor dem Foundry-Backend.
- **Begründung:** nutzungsbasiert sehr günstig, Entra-ID-Authentifizierung integriert, für genau ein Backend ausreichend schlank.
- **Warum nicht APIM:** APIM Consumption ist zwar günstig, unterstützt aber keine VNet-Integration/Private Endpoints und passt damit nicht zum Sicherheitskonzept. APIM mit VNet (Developer/Premium) ist für die Cheap-Variante zu teuer.
- **Nachrüst-Option:** APIM erst, wenn mehrere Backends, zentrale Quotas/Rate-Limits oder Request-Transformationen benötigt werden.

### 2. Netzwerksicherheit
- Foundry ist PaaS und wird **nicht klassisch ins Subnet deployed**, sondern über **Private Endpoints + Managed VNet** angebunden; öffentlicher Netzwerkzugriff wird deaktiviert.
- **Storage Account** und **Key Vault** ebenfalls nur über Private Endpoints erreichbar, Public Access aus.
- **Einzige öffentliche Komponente:** Azure Functions mit obligatorischer **Entra-ID-Authentifizierung**, optional **IP-Allowlist**.
- Functions erhält **VNet-Integration**, um die privaten Backends zu erreichen.
- Durchgängig **Managed Identity**; Secrets ausschließlich im Key Vault, keine Schlüssel im Code.

### 3. Ressourcen
**Pflicht (Minimal-Set):**
- Resource Group
- Microsoft Foundry + AI Services
- Storage Account (privat)
- Key Vault (privat)
- VNet + Subnet + Private DNS Zones
- Azure Functions (Flex Consumption) mit VNet-Integration
- Log Analytics Workspace + Application Insights
- User-Assigned Managed Identity
- Azure Budgets + Cost Alerts

**Bewusst nicht enthalten (später optional):**
- Azure AI Search (für RAG)
- Container Registry (eigene Images)
- Defender for Cloud
- Azure Firewall (Egress-Kontrolle, für die Cheap-Variante zu teuer)
- APIM (siehe Entscheidung 1)

## Offene Punkte / nächste Schritte
- IP-Allowlist für Functions: ja/nein und welche CIDRs?
- Region und Redundanz (LRS/ZRS) festlegen
- Deployment als IaC (Bicep/Terraform) für Reproduzierbarkeit
- Schwellenwerte für Budgets/Cost Alerts definieren
