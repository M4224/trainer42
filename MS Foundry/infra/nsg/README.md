# NSG-Baseline Terraform

Dieser Ordner erstellt zwei Network Security Groups und ordnet sie den vorhandenen Subnets zu. Das Shared VNet muss bereits erfolgreich deployed sein.

## Enthalten

- `pj-cs-p-tf-nsg` fuer `pj-cs-p-runner-snet`
- Eigene Regel `DenyAllInbound` mit Prioritaet 100: saemtlicher eingehender Traffic wird denied.
- `pj-cs-p-func-nsg` fuer `pj-cs-p-func-snet`
- Vorerst keine eigenen Functions-Regeln. Die Azure-Standardregeln bleiben aktiv.
- Zwei Subnet-NSG-Zuordnungen

## Bewusst nicht enthalten

- Keine Runner-VM und keine Public IP
- Keine Function App oder Foundry-Ressource
- Keine Private Endpoints und keine Private-Endpoint-NSG
- Keine Aenderung an `privateEndpointNetworkPolicies`
- Keine restriktive Outbound-Matrix fuer Functions oder einen spaeteren Runner
- Kein Bastion, NAT Gateway oder Firewall

## Warum vorerst keine Private-Endpoint-NSG?

NSG-Filterung fuer Private Endpoints erfordert aktivierte Netzwerkrichtlinien am Subnet. Diese Einstellung wirkt auf alle Private Endpoints im Subnet. Ausserdem koennen Dienste eigene Portanforderungen haben. Das wird erst zusammen mit der konkreten Endpoint- und Port-Matrix umgesetzt.

Siehe [Microsoft Learn: Netzwerkrichtlinien fuer Private Endpoints](https://learn.microsoft.com/en-us/azure/private-link/disable-private-endpoint-network-policy).

## Functions-Outbound

Die Functions-NSG enthaelt absichtlich noch keine eigene Deny-Regel. Externe Abhängigkeiten wie Entra ID, Monitoring, Deployment-Storage und gegebenenfalls weitere HTTPS-Ziele muessen zuerst inventarisiert werden. Sonst koennte die Function App unbrauchbar werden.

## Voraussetzungen

1. Das VNet und alle drei Subnets existieren in `pj-cs-p-rg`.
2. Der Container `tfstate` existiert im Storage Account `pjcspsacc`.
3. Die ausfuehrende Identitaet besitzt `Storage Blob Data Contributor` am State-Container sowie ausreichende Rechte an der Resource Group.
4. Die Cloud Shell oder der Admin-Rechner kann den State-Storage netzwerkseitig erreichen.
5. `Microsoft.Network` ist als Resource Provider registriert.

## Ausfuehren

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan -out=nsg.tfplan
# Erst nach Pruefung des Plans:
terraform apply nsg.tfplan
```

Erwartet werden **4 neue Ressourcen**: zwei NSGs und zwei Zuordnungen. Falls der Plan Aenderungen oder Loeschungen an bestehenden Ressourcen enthaelt, nicht anwenden.

Der State Key lautet `ms-foundry/nsg.tfstate`. Nach dem Apply sollte ein erneuter Plan **No changes** melden. Anschliessend auch im Ordner `../vnet` einen Plan auf unerwuenschte Drift pruefen.
