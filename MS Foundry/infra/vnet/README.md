# VNet Terraform

Dieser Ordner erstellt ausschliesslich das Shared VNet und drei Subnets in der vorhandenen Resource Group `pj-cs-p-rg` in `swedencentral`.

## Deployment-Stand

Am **2027-01-01** wurde die Konfiguration über Azure Cloud Shell angewendet: **4 Ressourcen erstellt, 0 geändert, 0 gelöscht**. Ein anschließender `terraform plan` meldete **No changes**.

## Enthalten

- `pj-cs-p-vnet` mit `10.42.0.0/16`
- `pj-cs-p-runner-snet` mit `10.42.10.0/26`
- `pj-cs-p-func-snet` mit `10.42.20.0/26` und Delegierung an `Microsoft.App/environments`
- `pj-cs-p-pe-snet` mit `10.42.30.0/26`

## Nicht enthalten

- Keine Runner-VM und keine Public IP
- Keine Function App oder Foundry-Ressource
- Keine Private Endpoints
- Keine NSGs und NSG-Zuordnungen
- Kein State-Container und keine Provider-Registrierung

## Voraussetzungen

1. Die Resource Group `pj-cs-p-rg` existiert.
2. Der Container `tfstate` existiert im Storage Account `pjcspsacc`.
3. Die ausfuehrende Identitaet besitzt `Storage Blob Data Contributor` am State-Container sowie ausreichende Rechte an der Resource Group.
4. Die Identitaet kann den State-Storage ueber ARM und, falls abgesichert, ueber Private Endpoint und Private DNS erreichen.
5. `Microsoft.Network` und `Microsoft.App` sind als Resource Provider registriert. Die automatische Registrierung ist im Provider absichtlich deaktiviert.
6. `10.42.0.0/16` wurde auf Ueberschneidungen mit vorhandenen Netzen geprueft.

Provider bei Bedarf einmalig mit einem administrativen Konto registrieren:

```bash
az provider register --namespace Microsoft.Network
az provider register --namespace Microsoft.App
```

Den State-Container bei Bedarf mit Entra ID statt Storage Key anlegen:

```bash
az storage container create \
  --name tfstate \
  --account-name pjcspsacc \
  --auth-mode login
```

## Ausfuehren

Lokal mit `az login` oder in der Pipeline mit OIDC beziehungsweise Managed Identity:

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan -out=vnet.tfplan
terraform apply vnet.tfplan
```

Der Backend verwendet Entra ID und den State-Key `ms-foundry/vnet.tfstate`. Vor einem produktiven Apply muss der Plan geprueft und freigegeben werden.
