# ☁️ Azure **Palo Alto Next Generation Firewall (Virtual Hub, Local Rulestack)** Terraform Module

> Deploys a Cloud NGFW by Palo Alto Networks firewall into a **Virtual WAN hub**, enforcing policy from an Azure-native local rulestack. Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D%201.12.0-7B42BC?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)
[![Provider](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure&logoColor=white)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](#)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](#)
[![Resources](https://img.shields.io/badge/1%20resource%20%C2%B7%204%20blocks-2E7D32)](#)
[![Posture](https://img.shields.io/badge/plan--only-004578)](#)

---

## 🧩 Overview

- 🔥 Creates **one** `azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack` — the resource that makes an Azure-native rulestack actually inspect traffic, on the **Virtual WAN** deployment model.
- 🌐 Attaches the firewall to a **Virtual WAN hub** through a required **network virtual appliance** slot, with the public addresses it presents and any dedicated egress NAT addresses.
- 🧭 Reads back the **subnets Azure assigned inside the hub** and the **address user-defined routes must point at** — none of which the caller chooses here.
- 🚪 Publishes inbound services through **destination NAT** rules, keyed by name, and reports every incomplete rule **by name**.
- 🔎 Configures **no policy whatsoever**. Rules, prefix lists, FQDN lists and certificates all live on the rulestack.

> 💡 **Why it matters:** a rulestack full of carefully reviewed rules inspects nothing until a firewall references it. This module is that reference for Virtual WAN — and unlike its Virtual Network twin, it needs an appliance slot to exist first, and lets Azure pick its subnets.

---

## ❤️ Support this project

If this module saves you time:

- ⭐ **Star the repository** — it genuinely helps others find it.
- 💼 **Connect on LinkedIn** — [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee** — [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart TB
  RG["terraform-azurerm-resource-group"]
  VNET["terraform-azurerm-virtual-network: the VNet a VNET-deployed firewall is placed into, with its trusted and untrusted subnets"]
  VWAN["terraform-azurerm-virtual-wan"]
  VHUB["terraform-azurerm-virtual-hub: the Virtual WAN hub. It supplies BOTH the resource group and the region of anything registered against it"]
  PUBIP["terraform-azurerm-public-ip: the addresses a firewall presents, and its egress NAT addresses. Passed by Resource ID"]
  KV["terraform-azurerm-key-vault: holds the certificate a non-self-signed rulestack certificate points at, and its private key"]

  RULESTACK["terraform-azurerm-palo-alto-local-rulestack: six threat-prevention engines and nothing else. Creating it does NOT commit it"]
  RULE["terraform-azurerm-palo-alto-local-rulestack-rule: the traffic policy. PRIORITY is its identity and is force-new. Creating or updating a rule COMMITS the whole rulestack -- deleting one does NOT"]
  PREFIXLIST["terraform-azurerm-palo-alto-local-rulestack-prefix-list: a named set of CIDR blocks, every entry validated as a real CIDR. Usable from BOTH sides of a rule's match"]
  FQDNLIST["terraform-azurerm-palo-alto-local-rulestack-fqdn-list: a named set of domain names. The provider validates only that each entry is NOT EMPTY, and the list is usable from a rule's DESTINATION ONLY"]
  CERTIFICATE["terraform-azurerm-palo-alto-local-rulestack-certificate: either self-signed or a Key Vault reference, and THREE of its arguments are force-new. Its DELETE does not commit"]
  TRUSTASSOC["terraform-azurerm-palo-alto-local-rulestack-outbound-trust-certificate-association: a SINGLETON that sets one property on the rulestack"]
  UNTRUSTASSOC["terraform-azurerm-palo-alto-local-rulestack-outbound-untrust-certificate-association: the independent twin, and a true clone of it"]
  FWVNET["terraform-azurerm-palo-alto-next-generation-firewall-virtual-network-local-rulestack: THE RESOURCE THAT MAKES ALL OF THE ABOVE INSPECT TRAFFIC. Takes its REGION from the rulestack, carries no policy of its own, and takes HOURS to create"]
  FWVHUB["terraform-azurerm-palo-alto-next-generation-firewall-virtual-hub-local-rulestack: the Virtual WAN twin of the VNet firewall, and NOT a clone of it. It REQUIRES an appliance slot, and Azure -- not the caller -- assigns its trusted and untrusted subnets. FIVE force-new fields against the VNet variant's three"]
  APPLIANCE["terraform-azurerm-palo-alto-virtual-network-appliance: the family's odd one out. It creates a MICROSOFT.NETWORK resource, not a Cloud NGFW one, and the only thing making it Palo Alto is a delegation string the provider hardcodes. No locks, no commits, no rulestack"]
  FWVHUBPANO["terraform-azurerm-palo-alto-next-generation-firewall-virtual-hub-panorama: the same Virtual WAN plumbing as its rulestack-managed twin, with policy moved OUT of Azure. It takes NO rulestack, takes a REGION as a real argument, takes NO locks and NO commits, and has SIX force-new fields"]

  MODEL["A FIREWALL PICKS EXACTLY ONE POLICY MANAGEMENT MODEL: an Azure Rulestack managed natively in Azure, Palo Alto Panorama, or Strata Cloud Manager. That single choice is why there are SIX firewall resources -- two deployment models times three management models -- and it is what decides whether this rulestack is used at all"]

  PANORAMA["Palo Alto Panorama: NOT an Azure resource and NOT a Terraform resource. Where every rule, address object, service and profile lives for a Panorama-managed firewall. Terraform passes one opaque base64 registration blob and can see none of the policy"]

  FWVNETPANO["terraform-azurerm-palo-alto-next-generation-firewall-virtual-network-panorama: Panorama policy on the Virtual Network deployment model, which CLOSES the Panorama pair. It needs NO appliance, its network profile has NO force-new fields so the VNet and both subnets change in place, and it is the only firewall here whose DELETE allows 3 hours"]
  FWVNETSCM["terraform-azurerm-palo-alto-next-generation-firewall-virtual-network-strata-cloud-manager: policy in Palo Alto SaaS. It carries a managed identity -- a thing only the two Strata variants in this family have -- and its tenant name is validated by a LIVE SUBSCRIPTION-SCOPED API CALL AT PLAN TIME -- so a plan needs real Azure access. Its default billing plan is NOT the stop-sell one"]
  FWVHUBSCM["terraform-azurerm-palo-alto-next-generation-firewall-virtual-hub-strata-cloud-manager: the sixth and last firewall, CLOSING THIS FAMILY. It combines the Virtual WAN plumbing -- appliance prerequisite, Azure-assigned subnets, SIX force-new fields -- with Strata policy and its PLAN-TIME tenant check. Every fact it states already had a name elsewhere in the family"]
  SCM["Palo Alto Strata Cloud Manager: a SaaS tenant, NOT an Azure resource and NOT a Terraform resource. Where every rule lives for a Strata-managed firewall. Terraform passes only its NAME, and the provider checks that name exists at PLAN time"]
  UAI["terraform-azurerm-user-assigned-identity: the identity a Strata-managed firewall can reference. USER-ASSIGNED ONLY -- there is no system-assigned option -- so it is a prerequisite resource, and it is where principal_id and client_id are read from"]

  RG -->|"resource_group_name and location. BOTH force-new, along with the name"| RULESTACK
  RG -->|"resource_group_name"| VNET
  RG -->|"resource_group_name"| VWAN
  RG -->|"resource_group_name, force-new. NOTE the firewall takes no location argument at all"| FWVNET
  RG -->|"resource_group_name, force-new. It need NOT be the hub's resource group, and no location argument exists here either"| FWVHUB
  RG -->|"resource_group_name AND location, both force-new. BOTH Panorama-managed firewalls take a region as an argument, because neither has a rulestack to read one from"| FWVHUBPANO
  VWAN -->|"the virtual wan id"| VHUB

  RULESTACK -->|"the RULESTACK ID, and a rule is where policy actually lives. A create or update here COMMITS the rulestack"| RULE
  RULESTACK -->|"the rulestack id, force-new. All three writes lock AND commit, delete included"| PREFIXLIST
  RULESTACK -->|"the rulestack id, force-new. Its create does NOT wait for its own write"| FQDNLIST
  RULESTACK -->|"the rulestack id, force-new. Unlike the two lists, this child's DELETE does not commit"| CERTIFICATE
  KV -.->|"a VERSIONLESS certificate URI. Under the pinned provider line the validator accepts any nested item"| CERTIFICATE

  PREFIXLIST -->|"the prefix list ID, which BOTH a rule's source and its destination can reference"| RULE
  FQDNLIST -->|"the fqdn list ID, which ONLY a rule's destination can reference"| RULE
  CERTIFICATE -->|"the certificate id, for a rule's inbound SSL inspection"| RULE
  CERTIFICATE -->|"the certificate ID, and also the association's own Terraform resource id"| TRUSTASSOC
  CERTIFICATE -->|"the certificate ID, same contract as the trust twin"| UNTRUSTASSOC
  TRUSTASSOC -.->|"writes securityServices.outboundTrustCertificate ON THE RULESTACK, then commits"| RULESTACK
  UNTRUSTASSOC -.->|"writes securityServices.outboundUnTrustCertificate ON THE RULESTACK, then commits"| RULESTACK

  RULESTACK -->|"THE PAYOFF EDGE: the rulestack id, NOT force-new so the policy can be swapped in place. It also DECIDES THE FIREWALL'S REGION"| FWVNET
  VNET -->|"virtual_network_id, plus the trusted and untrusted subnet ids. Both subnets are OPTIONAL to the provider and needed in practice"| FWVNET
  PUBIP -->|"public ip Resource IDs: the addresses presented, the egress NAT addresses, and any DNAT frontend"| FWVNET

  RULESTACK -->|"THE SAME PAYOFF EDGE, on the Virtual WAN side: the rulestack id, not force-new, and it decides this firewall's region too"| FWVHUB
  VHUB -->|"virtual_hub_id, FORCE-NEW here unlike anything in the VNet variant's profile. No subnet ids are passed: Azure assigns them inside the hub"| FWVHUB
  PUBIP -->|"public ip Resource IDs: the addresses presented, the egress NAT addresses, and any DNAT frontend"| FWVHUB
  VHUB -->|"virtual_hub_id, force-new and the ONLY input besides the name. The provider takes the resource group from this ID and READS the hub for its location"| APPLIANCE
  APPLIANCE -->|"network_virtual_appliance_id: a REQUIRED and FORCE-NEW hard prerequisite. Create the appliance first, and note it needs MICROSOFT.NETWORK rights rather than Cloud NGFW ones"| FWVHUB

  VHUB -->|"virtual_hub_id, force-new. THE SAME provider schema helper the rulestack-managed hub firewall uses, so the whole network profile behaves identically"| FWVHUBPANO
  APPLIANCE -->|"network_virtual_appliance_id: the SAME required, force-new prerequisite. The deployment model is unchanged by moving policy out of Azure"| FWVHUBPANO
  PUBIP -->|"public ip Resource IDs: the addresses presented, the egress NAT addresses, and any DNAT frontend"| FWVHUBPANO
  PANORAMA -.->|"a base64-encoded registration config, supplied as ONE OPAQUE ARGUMENT. It carries the credential that authenticates the firewall, and Azure decodes it and reports its parts back as computed attributes"| FWVHUBPANO

  RG -->|"resource_group_name AND location, both force-new. Like its Virtual WAN twin and unlike the rulestack-managed firewalls, this one takes a region"| FWVNETPANO
  VNET -->|"virtual_network_id plus the trusted and untrusted subnet ids. NONE of them force-new here, so all three change in place -- and both subnets are OPTIONAL to the provider and needed in practice"| FWVNETPANO
  PUBIP -->|"public ip Resource IDs: the addresses presented, the egress NAT addresses, and any DNAT frontend"| FWVNETPANO
  PANORAMA -.->|"the SAME opaque base64 registration argument as the Virtual WAN variant. No appliance and no rulestack are involved at all"| FWVNETPANO

  RG -->|"resource_group_name AND location, both force-new. Every firewall whose policy lives outside Azure takes a region, because none of them has a rulestack to read one from"| FWVNETSCM
  VNET -->|"virtual_network_id plus the trusted and untrusted subnet ids. NONE force-new, and both subnets are OPTIONAL to the provider and needed in practice"| FWVNETSCM
  PUBIP -->|"public ip Resource IDs: the addresses presented, the egress NAT addresses, and any DNAT frontend"| FWVNETSCM
  SCM -.->|"strata_cloud_manager_tenant_name: a NAME, not a Resource ID and not a blob. The provider lists the subscription's available tenants during PLAN and fails the plan if this one is not among them"| FWVNETSCM
  UAI -.->|"identity_ids, optional. What the identity GRANTS is undocumented -- the provider's own docs for this block are copied from an unrelated resource -- so this suite attaches none by default"| FWVNETSCM

  RG -->|"resource_group_name AND location, both force-new. It need NOT be the hub's resource group"| FWVHUBSCM
  VHUB -->|"virtual_hub_id, FORCE-NEW. The SAME provider schema helper the other two Virtual WAN firewalls use, so the whole network profile behaves identically"| FWVHUBSCM
  APPLIANCE -->|"network_virtual_appliance_id: the SAME required, force-new prerequisite, needing MICROSOFT.NETWORK rights rather than Cloud NGFW ones"| FWVHUBSCM
  PUBIP -->|"public ip Resource IDs: the addresses presented, the egress NAT addresses, and any DNAT frontend"| FWVHUBSCM
  SCM -.->|"strata_cloud_manager_tenant_name, checked against the subscription's available tenants during PLAN -- the same live call as its Virtual Network twin"| FWVHUBSCM
  UAI -.->|"identity_ids, optional and of undocumented purpose. The only two firewalls here that can take an identity are the two Strata variants"| FWVHUBSCM

  MODEL -.->|"choosing Azure Rulestack is what makes this rulestack relevant"| FWVNET
  MODEL -.->|"choosing Azure Rulestack, on the Virtual WAN deployment model"| FWVHUB
  MODEL -.->|"choosing Panorama on the Virtual WAN deployment model: the rulestack and every module above it become irrelevant"| FWVHUBPANO
  MODEL -.->|"choosing Panorama on the Virtual Network deployment model: with both Panorama firewalls authored, this branch of the family is complete"| FWVNETPANO
  MODEL -.->|"choosing Strata Cloud Manager on the Virtual Network deployment model: the rulestack branch becomes irrelevant, and policy leaves Azure entirely"| FWVNETSCM
  MODEL -.->|"choosing Strata Cloud Manager on the Virtual WAN deployment model. With this authored, ALL SIX firewall resources and every rulestack child are modules -- the family is COMPLETE"| FWVHUBSCM

  classDef me fill:#0078D4,stroke:#004578,color:#ffffff
  classDef keystone fill:#004578,stroke:#002438,color:#ffffff
  classDef sibling fill:#F3F6F9,stroke:#8A9BA8,color:#1B1F23
  class RULESTACK,RULE,PREFIXLIST,FQDNLIST,CERTIFICATE,TRUSTASSOC,UNTRUSTASSOC,FWVNET,FWVHUB,APPLIANCE,FWVHUBPANO,FWVNETPANO,FWVNETSCM,FWVHUBSCM me
  class MODEL keystone
  class RG,VNET,VWAN,VHUB,PUBIP,KV,PANORAMA,SCM,UAI sibling
```

---

## 🧬 What this module builds

```mermaid
flowchart TB
  NAME["name: force-new. Alphanumerics and dashes, 1 to 128, and no leading or trailing dash -- the provider checks the dash rule SEPARATELY from its character regex"]
  RGN["resource_group_name: force-new via commonschema, which a schema dump does not reveal. Places the firewall record only, and need not be the hub's group"]
  RSID["rulestack_id: NOT force-new, so the entire policy can be swapped in place. It also DECIDES THE REGION -- there is no location argument"]
  NP["network_profile: REQUIRED, MinItems 1. Carries virtual_hub_id and network_virtual_appliance_id, BOTH FORCE-NEW, plus the public ip ids, the egress NAT ids and the trusted ranges"]
  DNS["dns_settings: optional. use_azure_dns and dns_servers CONFLICT, provider-enforced, so both default to null. dns_servers takes AT MOST TWO IPv4 addresses"]
  DNAT["destination_nat: optional, keyed by name. The frontend takes a Public IP RESOURCE ID and the backend a bare IPv4 ADDRESS. Neither block is required, so an incomplete rule applies and does nothing"]
  PLAN["marketplace_offer_id force-new, and plan_id NOT force-new. Both left unset so the provider's own defaults apply -- read the stop-sell note on plan_id first"]
  TAGSTIMEOUTS["tags, rare in this family, plus all four timeouts: create 3h, update 3h, delete 2h, read 5m"]

  THIS["azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this -- the keystone. It carries NO POLICY: the rulestack does. Create and update LOCK the rulestack; nothing here COMMITS it"]

  IDOUT["id, then name, then the applied resource group, rulestack, offer, plan and tags"]
  COMPUTED["THE AZURE-ASSIGNED VALUES, all computed and unknown until after an apply: trusted_subnet_id, untrusted_subnet_id, ip_of_trust_for_user_defined_routes, public_ip_addresses, egress_nat_ip_addresses and azure_dns_servers"]
  PARSED["The parsed placement facts: rulestack, hub and appliance names and resource groups, plus whether the firewall sits in the rulestack's group and in the hub's"]
  SURFACE["THE EXPOSURE SURFACE: the DNAT rule names, their frontend ports, whether anything is published at all, and the incomplete rules BY NAME so a failing check block can say which"]
  CONSTANTS["Twelve constants for what no plan shows: the stop-sell billing default, the monthly billing cycle no argument controls, the region coming from the rulestack, the five force-new fields, the Azure-assigned subnets, the appliance prerequisite, the lock-without-commit behavior, the uncommitted-policy trap, the hours-long writes, the DNAT id-versus-address asymmetry, where policy actually lives, and the pre-create existence check a caller-side provider feature can skip"]

  NAME --> THIS
  RGN --> THIS
  RSID --> THIS
  NP --> THIS
  DNS --> THIS
  DNAT --> THIS
  PLAN --> THIS
  TAGSTIMEOUTS --> THIS

  THIS --> IDOUT
  THIS --> COMPUTED
  THIS --> PARSED
  THIS --> SURFACE
  THIS --> CONSTANTS

  classDef me fill:#0078D4,stroke:#004578,color:#ffffff
  classDef keystone fill:#004578,stroke:#002438,color:#ffffff
  classDef sibling fill:#F3F6F9,stroke:#8A9BA8,color:#1B1F23
  class THIS keystone
  class IDOUT,COMPUTED,PARSED,SURFACE,CONSTANTS me
  class NAME,RGN,RSID,NP,DNS,DNAT,PLAN,TAGSTIMEOUTS sibling
```

**Resource inventory**

| Resource | Count | Notes |
|---|---|---|
| `azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack` | 1 (`this`) | The keystone. Carries placement and plumbing, and no policy. |
| `network_profile` | 1, required | The provider marks it `MinItems 1`. Two of its fields are force-new. |
| `dns_settings` | 0 or 1 | Its two fields conflict, provider-enforced. |
| `destination_nat` | 0..n | Keyed by name in this module; a list in the provider. |
| `timeouts` | 0 or 1 | All four operations. |

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Provider block | **None here.** The caller configures the provider, its auth, its subscription and its mandatory `features {}` block. |

**Schema notes that bite** — each verified against the live provider schema and its source at the pinned tag:

- 🔴 **There is no `location` argument.** The provider reads the referenced rulestack, normalizes its location, and creates the firewall there. The rulestack's location is itself force-new.
- 🔴 **Five fields are force-new, not three.** `name`, `resource_group_name`, `marketplace_offer_id`, **and both `network_profile.virtual_hub_id` and `network_profile.network_virtual_appliance_id`**. The Virtual Network variant's network profile has no force-new fields at all, so a reader arriving from it undercounts by two.
- 🔴 **The default `plan_id` is a stop-sell plan under the pinned provider line.** See *Architecture Notes*.
- 🔴 **`network_virtual_appliance_id` is required**, so an appliance slot must be registered against the hub before this firewall can be created — a `Microsoft.Network` resource, not a Cloud NGFW one.
- 🔴 **`trusted_subnet_id`, `untrusted_subnet_id` and `ip_of_trust_for_user_defined_routes` are computed.** Azure assigns them. The Virtual Network variant takes the two subnets as optional *inputs*.
- ⚠️ **`resource_group_name` is force-new through `commonschema.ResourceGroupName()`**, which supplies Required, ForceNew and a validator together — invisible in a schema dump.
- ⚠️ **`dns_servers` accepts at most TWO entries**, and each must be a bare IPv4 address. The ceiling is a `MaxItems` the argument's type does not reveal.
- ⚠️ **`use_azure_dns` and `dns_servers` conflict**, provider-enforced.
- ⚠️ **A DNAT rule's frontend takes a Public IP Resource ID; its backend takes a bare IPv4 address** — under a field the provider names `public_ip_address`. Neither block is required, so an incomplete rule applies and forwards nothing.
- ⚠️ **`trusted_address_ranges` accepts a CIDR block OR a bare IPv4 address.** The sibling prefix list resource rejects the bare form.
- ⚠️ **Create and update take a lock on the rulestack; delete takes none; nothing commits.**
- ⚠️ **Create and update allow 3 hours, delete 2 hours**, against 5 minutes for read.
- ℹ️ **`tags` exist here.** In this family only the two firewalls and the rulestack's rule expose them.

---

## 🔑 Required Azure RBAC Roles / Permissions

| Permission | Scope | Why |
|---|---|---|
| `PaloAltoNetworks.Cloudngfw/firewalls/write` | the target resource group | Create and update |
| `PaloAltoNetworks.Cloudngfw/firewalls/read` | the target resource group | Refresh, and the pre-create existence check |
| `PaloAltoNetworks.Cloudngfw/firewalls/delete` | the target resource group | Destroy |
| `PaloAltoNetworks.Cloudngfw/localRulestacks/read` | the rulestack | The create reads it — that is where the region comes from |
| `Microsoft.Network/networkVirtualAppliances/read` | the appliance | Referencing the appliance slot |
| `Microsoft.Network/virtualHubs/read` | the hub | Referencing the hub |
| `Microsoft.Network/publicIPAddresses/join/action` | each public IP | Attaching addresses |

- 🔴 **`Network Contributor` is not the right role for this resource.** The firewall is a `PaloAltoNetworks.Cloudngfw` record, so `Microsoft.Network/*` grants nothing on `firewalls/*`.
- 🔴 **But creating this firewall's PREREQUISITE needs exactly that.** The appliance is a `Microsoft.Network/networkVirtualAppliances` resource, so the two halves of a working Virtual WAN deployment need **two different permission sets**, and an identity that can create the firewall may be unable to create the thing it requires.
- ⚠️ **`rulestack_id` is not force-new, so whoever can update this resource can swap the firewall's entire policy in place**, in one apply, without touching a single rule.
- **No credential is read or emitted.** Plan access here is not credential access.

---

## Azure Prerequisites

- A **Cloud NGFW by Palo Alto Networks** Marketplace subscription, and the `PaloAltoNetworks.Cloudngfw` resource provider registered.
- An existing **local rulestack**. **Its region is the firewall's region.**
- A **Virtual WAN and a virtual hub**, and an **`azurerm_palo_alto_virtual_network_appliance` registered against that hub** — a hard prerequisite, created by a separate module with different permissions.
- At least one existing **Public IP**, in the rulestack's region.
- A billing plan chosen deliberately — see *Architecture Notes*.
- Rules on the rulestack **and a commit**, for the firewall to enforce anything.

---

## 📁 Module Structure

```
terraform-azurerm-palo-alto-next-generation-firewall-virtual-hub-local-rulestack/
├── providers.tf    # required_version + the pinned azurerm; no provider block
├── variables.tf    # 10 deeply-typed inputs, 23 validation rules
├── main.tf         # 39 locals + the single keystone resource
├── outputs.tf      # 55 outputs: 7 passthrough, 36 derived, 12 constant
├── README.md       # this file
├── SCOPE.md        # the cross-module contract
├── LICENSE         # MIT
└── .gitignore
```

---

## ⚙️ Quick Start

```hcl
module "firewall" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-palo-alto-next-generation-firewall-virtual-hub-local-rulestack.git?ref=v1.0.0"

  name                = "fw-hub-eastus"
  resource_group_name = "rg-wan-eastus"
  rulestack_id        = module.rulestack.id

  network_profile = {
    virtual_hub_id               = module.hub.id
    network_virtual_appliance_id = module.appliance.id
    public_ip_address_ids        = [module.pip_firewall.id]
  }
}
```

> ℹ️ The caller configures `provider "azurerm" { features {} }`, its auth and its subscription. This module declares none of them, and the provider will not initialize without that block.
>
> ⚠️ There is no `location` here on purpose — the firewall lands in the rulestack's region.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `name` | `string` | the caller. **Force-new** |
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` → `name`. **Force-new** |
| `rulestack_id` | `string` | `terraform-azurerm-palo-alto-local-rulestack` → `id`. Not force-new, and it sets the region |
| `network_profile.virtual_hub_id` | `string` | `terraform-azurerm-virtual-hub` → `id`. **Force-new** |
| `network_profile.network_virtual_appliance_id` | `string` | `terraform-azurerm-palo-alto-virtual-network-appliance` → `id`. **Force-new, and required** |
| `network_profile.public_ip_address_ids` | `list(string)` | `terraform-azurerm-public-ip` → `id`. **Required** |
| `network_profile.egress_nat_ip_address_ids` | `list(string)` | `terraform-azurerm-public-ip` → `id` |
| `dns_settings`, `destination_nat` | `object` / `map(object)` | the caller, plus `terraform-azurerm-public-ip` for each DNAT frontend |
| `marketplace_offer_id`, `plan_id` | `string` | the caller. **Read the `plan_id` note** |
| `tags`, `timeouts` | — | the caller |

**Emits** — the `id` first; the full list is in *Outputs*.

| Output | Consumed by |
|---|---|
| `id` | state, downstream references |
| `ip_of_trust_for_user_defined_routes` | **route tables that send traffic through this firewall** |
| `trusted_subnet_id`, `untrusted_subnet_id` | review, and anything keyed on the Azure-assigned subnets |
| `destination_nat_rules_are_all_complete` | `check` blocks |
| `publishes_inbound_services` | `check` blocks |

---

## 📚 Example Library

The examples below share one set of supporting resources, declared **once** here so each example can stay focused on the firewall itself:

```hcl
# --- shared supporting infrastructure, referenced by the examples that follow ---
module "rg" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"
  name     = "rg-wan-eastus"
  location = "eastus"
}

module "wan" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-virtual-wan.git?ref=v1.0.0"
  name                = "vwan-core"
  resource_group_name = module.rg.name
  location            = module.rg.location
}

module "hub" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-virtual-hub.git?ref=v1.0.0"
  name                = "vhub-edge-eastus"
  resource_group_name = module.rg.name
  location            = module.rg.location
  virtual_wan_id      = module.wan.id
  address_prefix      = "10.100.0.0/23"
}

module "appliance" {
  source         = "git::https://github.com/microsoftexpert/terraform-azurerm-palo-alto-virtual-network-appliance.git?ref=v1.0.0"
  name           = "nva-edge-eastus"
  virtual_hub_id = module.hub.id
}

module "rulestack" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-palo-alto-local-rulestack.git?ref=v1.0.0"
  name                = "rs-edge"
  resource_group_name = module.rg.name
  location            = module.rg.location
}

# a SECOND rulestack, used only by the policy-swap example. It must be in the same region as the
# first, because the firewall's region came from the original one and is now fixed.
module "rulestack_v2" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-palo-alto-local-rulestack.git?ref=v1.0.0"
  name                = "rs-edge-v2"
  resource_group_name = module.rg.name
  location            = module.rg.location
}

module "pip_firewall" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-public-ip.git?ref=v1.0.0"
  name                = "pip-fw-1"
  resource_group_name = module.rg.name
  location            = module.rg.location
}

module "pip_egress" {
  source              = "git::https://github.com/microsoftexpert/terraform-azurerm-public-ip.git?ref=v1.0.0"
  name                = "pip-fw-egress"
  resource_group_name = module.rg.name
  location            = module.rg.location
}

locals {
  fw_source = "git::https://github.com/microsoftexpert/terraform-azurerm-palo-alto-next-generation-firewall-virtual-hub-local-rulestack.git?ref=v1.0.0"
}
```

<details><summary><strong>1 · The smallest working call</strong></summary>

```hcl
module "firewall" {
  source = local.fw_source

  name                = "fw-hub-eastus"
  resource_group_name = module.rg.name
  rulestack_id        = module.rulestack.id

  network_profile = {
    virtual_hub_id               = module.hub.id
    network_virtual_appliance_id = module.appliance.id
    public_ip_address_ids        = [module.pip_firewall.id]
  }
}
```

> ⚠️ **This is not an "empty call".** Five things are required: the name, the resource group, the rulestack, the hub and the appliance — plus at least one public address. There is no configuration of this resource that the module can make safe on the caller's behalf, so it validates thoroughly instead.

</details>

<details><summary><strong>2 · Reading the subnets Azure assigned</strong></summary>

The Virtual WAN deployment model does not let you choose the firewall's subnets. Azure allocates them inside the hub and the provider reads them back:

```hcl
output "firewall_placement" {
  value = {
    trusted   = module.firewall.trusted_subnet_id
    untrusted = module.firewall.untrusted_subnet_id
  }
}
```

> ℹ️ Both are **computed**, so they are unknown until after an apply. A configuration ported from the Virtual Network variant will be carrying two subnet IDs with nowhere to put them.

</details>

<details><summary><strong>3 · Routing traffic through the firewall</strong></summary>

Creating the firewall does not send any traffic to it. That is a routing decision, made elsewhere, and this is the address it needs:

```hcl
output "next_hop_for_user_defined_routes" {
  value = module.firewall.ip_of_trust_for_user_defined_routes
}
```

> 🔒 **This is the most operationally important value the module emits.** A firewall that inspects nothing because nothing routes to it looks identical, in both plan and portal, to one that is working.

</details>

<details><summary><strong>4 · Dedicated egress NAT addresses</strong></summary>

```hcl
module "firewall" {
  source = local.fw_source

  name                = "fw-hub-eastus"
  resource_group_name = module.rg.name
  rulestack_id        = module.rulestack.id

  network_profile = {
    virtual_hub_id               = module.hub.id
    network_virtual_appliance_id = module.appliance.id
    public_ip_address_ids        = [module.pip_firewall.id]
    egress_nat_ip_address_ids    = [module.pip_egress.id]
  }
}
```

> 💡 Without these, outbound traffic leaves on the presented addresses, which makes outbound and inbound indistinguishable at the address level. `uses_dedicated_egress_nat_addresses` reports which arrangement is in force.

</details>

<details><summary><strong>5 · Trusted address ranges, in both accepted forms</strong></summary>

```hcl
network_profile = {
  virtual_hub_id               = module.hub.id
  network_virtual_appliance_id = module.appliance.id
  public_ip_address_ids        = [module.pip_firewall.id]

  trusted_address_ranges = [
    "10.0.0.0/8",     # a CIDR block
    "203.0.113.7",    # a bare IPv4 address -- also accepted here
  ]
}
```

> ℹ️ The provider's validator is an either-or of CIDR and IPv4, so this module accepts both rather than narrowing it. The **sibling prefix list resource rejects the bare form**, which is a genuine inconsistency worth knowing before you copy a list between them.

</details>

<details><summary><strong>6 · Custom DNS resolvers, and the two-server ceiling</strong></summary>

```hcl
dns_settings = {
  dns_servers = ["10.10.0.10", "10.10.0.11"]
}
```

> ⚠️ **Two is the maximum.** The provider sets `MaxItems 2` on this list, which nothing in the argument's type reveals. A third server is rejected at plan time.
>
> 🔒 This matters more than it looks: an FQDN list on the rulestack only matches names the firewall can actually resolve.

</details>

<details><summary><strong>7 · Azure-provided DNS instead</strong></summary>

```hcl
dns_settings = {
  use_azure_dns = true
}

# after apply:
output "resolvers_in_use" {
  value = module.firewall.azure_dns_servers
}
```

> ⚠️ `use_azure_dns` and `dns_servers` **conflict**, provider-enforced. Both fields default to null in this module precisely so that constraint stays active — a module-side default on either would satisfy it on every call and silently disable it.

</details>

<details><summary><strong>8 · Publishing an inbound service with destination NAT</strong></summary>

```hcl
destination_nat = {
  web-in = {
    protocol = "TCP"

    frontend_config = {
      public_ip_address_id = module.pip_firewall.id   # an ID
      port                 = 443
    }

    backend_config = {
      public_ip_address = "10.20.0.5"                 # a bare ADDRESS
      port              = 8443
    }
  }
}
```

> 🔴 **Note the asymmetry.** The frontend takes a Public IP **Resource ID**; the backend takes a bare **IPv4 address**, under a field the provider names `public_ip_address` even though it normally holds a private one. The two are not interchangeable, and this module validates each shape separately so the mistake is caught at plan time.

</details>

<details><summary><strong>9 · Catching a DNAT rule that does nothing</strong></summary>

The provider requires neither endpoint block, so a half-configured rule applies cleanly and forwards nothing:

```hcl
check "every_dnat_rule_is_complete" {
  assert {
    condition = module.firewall.destination_nat_rules_are_all_complete
    error_message = format(
      "DNAT rules missing a backend: %s. Missing a frontend: %s.",
      join(", ", module.firewall.destination_nat_rules_without_a_backend),
      join(", ", module.firewall.destination_nat_rules_without_a_frontend),
    )
  }
}
```

> 💡 The two lists carry **rule names**, so a failing check says which rule is broken rather than merely that one is.

</details>

<details><summary><strong>10 · Asserting an egress-only firewall publishes nothing</strong></summary>

```hcl
check "nothing_is_published_inbound" {
  assert {
    condition     = !module.firewall.publishes_inbound_services
    error_message = format(
      "This firewall is meant to be egress-only, but publishes: %s",
      join(", ", module.firewall.destination_nat_rule_names),
    )
  }
}
```

> 🔒 A cheap guard. Inbound exposure is the one thing on this resource that a reviewer reading a map of DNAT rules can miss at a glance.

</details>

<details><summary><strong>11 · Choosing a billing plan deliberately</strong></summary>

```hcl
module "firewall" {
  source = local.fw_source

  name                = "fw-hub-eastus"
  resource_group_name = module.rg.name
  rulestack_id        = module.rulestack.id
  plan_id             = "panw-cngfw-payg"   # chosen, not inherited

  network_profile = {
    virtual_hub_id               = module.hub.id
    network_virtual_appliance_id = module.appliance.id
    public_ip_address_ids        = [module.pip_firewall.id]
  }
}

check "the_billing_plan_was_chosen" {
  assert {
    condition     = !module.firewall.takes_the_providers_default_billing_plan
    error_message = "plan_id was left unset, so this firewall inherited the provider's default -- which is a stop-sell plan under the pinned provider line."
  }
}
```

> 🔴 **Read this before leaving `plan_id` unset.** Under the pinned provider line the default is `panw-cloud-ngfw-payg`, which the provider's own documentation describes as *"defined as stop sell"*, retained as the default only *"to not break any existing resources"*. This module does not choose a plan for you — a plan is a purchase, and this suite's secure-by-default rule covers exposure rather than spend.

</details>

<details><summary><strong>12 · Verifying the appliance and the firewall line up</strong></summary>

```hcl
check "the_appliance_belongs_to_the_same_hub" {
  assert {
    condition     = module.appliance.virtual_hub_id == module.firewall.virtual_hub_id
    error_message = "The appliance is registered against a different hub than the firewall references."
  }
}

output "placement" {
  value = {
    hub_group       = module.firewall.virtual_hub_resource_group
    appliance_group = module.firewall.network_virtual_appliance_resource_group
    firewall_group  = module.firewall.resource_group_name
    co_located      = module.firewall.firewall_is_in_the_virtual_hubs_resource_group
  }
}
```

> ℹ️ Nothing in the provider checks that the appliance you pass belongs to the hub you pass. Both are force-new, so getting it wrong is expensive to correct.

</details>

<details><summary><strong>13 · Swapping the enforced policy in place</strong></summary>

```hcl
module "firewall" {
  source = local.fw_source

  name                = "fw-hub-eastus"
  resource_group_name = module.rg.name
  rulestack_id        = module.rulestack_v2.id   # a different rulestack

  network_profile = {
    virtual_hub_id               = module.hub.id
    network_virtual_appliance_id = module.appliance.id
    public_ip_address_ids        = [module.pip_firewall.id]
  }
}
```

> 🔴 `rulestack_id` is **not** force-new. Changing it swaps the firewall's entire policy in a single in-place update — no rebuild, no downtime window, and no rule reviewed. Whoever can update this resource can do that.
>
> ⚠️ Both rulestacks must be in the same region as the firewall already is, since the region came from the original rulestack and is now fixed.

</details>

<details><summary><strong>14 · Timeouts, and why they are this long</strong></summary>

```hcl
timeouts = {
  create = "4h"
  update = "4h"
  delete = "3h"
  read   = "10m"
}
```

> ⚠️ The provider's own defaults are **create 3h, update 3h, delete 2h, read 5m** — an order of magnitude beyond every other resource in this family, whose writes are 30 minutes. Raise them if your environment is slower; do not lower them casually. **A cancelled create leaves a firewall that exists in Azure and not in state.**
>
> ℹ️ Terraform silently discards keys this object does not declare. There are exactly four.

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition</strong></summary>

The full Virtual WAN deployment, in dependency order: hub → appliance → rulestack and its policy → firewall → routing.

```hcl
# --- policy, built on the rulestack declared at the top of this library ---
module "prefix_list_corp" {
  source       = "git::https://github.com/microsoftexpert/terraform-azurerm-palo-alto-local-rulestack-prefix-list.git?ref=v1.0.0"
  name         = "corp-ranges"
  rulestack_id = module.rulestack.id
  prefix_list  = ["10.0.0.0/8", "172.16.0.0/12"]
}

module "fqdn_list_updates" {
  source       = "git::https://github.com/microsoftexpert/terraform-azurerm-palo-alto-local-rulestack-fqdn-list.git?ref=v1.0.0"
  name         = "vendor-updates"
  rulestack_id = module.rulestack.id
  fully_qualified_domain_names = ["updates.example.com"]
}

module "rule_allow_egress" {
  source       = "git::https://github.com/microsoftexpert/terraform-azurerm-palo-alto-local-rulestack-rule.git?ref=v1.0.0"
  name         = "allow-corp-to-vendor"
  rulestack_id = module.rulestack.id
  priority     = 1000
  action       = "Allow"
  applications = ["ssl", "web-browsing"]

  source_match      = { local_rulestack_prefix_list_ids = [module.prefix_list_corp.id] }
  destination_match = { local_rulestack_fqdn_list_ids = [module.fqdn_list_updates.id] }
}

# --- the firewall that makes all of the above inspect traffic ---
module "firewall" {
  source = local.fw_source

  name                = "fw-hub-eastus"
  resource_group_name = module.rg.name
  rulestack_id        = module.rulestack.id
  plan_id             = "panw-cngfw-payg"

  network_profile = {
    virtual_hub_id               = module.hub.id
    network_virtual_appliance_id = module.appliance.id
    public_ip_address_ids        = [module.pip_firewall.id]
    egress_nat_ip_address_ids    = [module.pip_egress.id]
    trusted_address_ranges       = ["10.0.0.0/8"]
  }

  dns_settings = {
    dns_servers = ["10.10.0.10", "10.10.0.11"]
  }

  destination_nat = {
    web-in = {
      protocol        = "TCP"
      frontend_config = { public_ip_address_id = module.pip_firewall.id, port = 443 }
      backend_config  = { public_ip_address = "10.20.0.5", port = 8443 }
    }
  }

  tags = { env = "prod", owner = "network-security" }
}

# --- the routing step this module does not perform ---
output "send_traffic_here" {
  value = module.firewall.ip_of_trust_for_user_defined_routes
}

check "policy_and_plumbing_are_both_sound" {
  assert {
    condition = alltrue([
      module.firewall.destination_nat_rules_are_all_complete,
      !module.firewall.takes_the_providers_default_billing_plan,
    ])
    error_message = "Either a DNAT rule is incomplete or the billing plan was inherited rather than chosen."
  }
}
```

> 🔴 **Two things this composition still does not do**, and neither produces an error: the rulestack is **not committed**, so the rules above are not in force; and nothing **routes traffic** to `ip_of_trust_for_user_defined_routes`. A firewall in exactly this state applies cleanly, reports healthy, and inspects nothing.

</details>

---

## 📥 Inputs

**Required** — `name`, `resource_group_name`, `rulestack_id`, `network_profile`.
**Optional** — `dns_settings`, `destination_nat`, `marketplace_offer_id`, `plan_id`, `tags`, `timeouts`.

<details><summary><strong>Full input schemas</strong></summary>

```hcl
name                = string          # force-new; [a-zA-Z0-9-]{1,128}, no leading/trailing dash
resource_group_name = string          # force-new via commonschema
rulestack_id        = string          # NOT force-new; sets the region

network_profile = object({
  virtual_hub_id               = string                    # REQUIRED, force-new
  network_virtual_appliance_id = string                    # REQUIRED, force-new
  public_ip_address_ids        = list(string)              # REQUIRED, at least one
  egress_nat_ip_address_ids    = optional(list(string))
  trusted_address_ranges       = optional(list(string))    # CIDR or bare IPv4
})

dns_settings = optional(object({
  use_azure_dns = optional(bool)         # null by default -- ConflictsWith dns_servers
  dns_servers   = optional(list(string)) # null by default; MAX 2, IPv4 only
}), null)

destination_nat = optional(map(object({  # keyed by rule name
  protocol = string                      # "TCP" or "UDP"
  frontend_config = optional(object({
    public_ip_address_id = string        # an ID
    port                 = number        # 1-65535
  }))
  backend_config = optional(object({
    public_ip_address = string           # a bare IPv4 ADDRESS
    port              = number           # 1-65535
  }))
})), {})

marketplace_offer_id = optional(string, null)  # force-new
plan_id              = optional(string, null)  # read the stop-sell note
tags                 = optional(map(string), {})
timeouts             = optional(object({ create, read, update, delete }), {})
```

**23 validation rules** cover: the name's three separate constraints, the resource group, the rulestack ID's shape anchored to `/localRulestacks/<name>`, the hub and appliance IDs each anchored to their own resource type, at-least-one public address, every address ID's shape, the trusted-range either-or, both DNS constraints including the two-server ceiling, all six DNAT constraints, the offer, the plan's length, and the timeout duration format.

</details>

---

## 🧾 Outputs

**55 outputs: 7 passthrough, 36 derived, 12 constant.** None is sensitive.

| Output | Description |
|---|---|
| `id` | The firewall's Resource ID |
| `name`, `resource_group_name`, `rulestack_id`, `marketplace_offer_id`, `plan_id`, `tags` | As applied, defaults included |
| `virtual_hub_id`, `network_virtual_appliance_id` | The two force-new references, as applied |
| `trusted_subnet_id`, `untrusted_subnet_id` | **Computed** — the subnets Azure assigned inside the hub |
| `ip_of_trust_for_user_defined_routes` | **Computed** — the next hop for routing traffic through this firewall |
| `public_ip_addresses`, `egress_nat_ip_addresses` | **Computed** — the addresses themselves, where the inputs took IDs |
| `azure_dns_servers` | **Computed** — the resolvers Azure assigned; empty unless `use_azure_dns` is set |
| `rulestack_name`, `rulestack_resource_group`, `rulestack_path_within_the_subscription` | Parsed from `rulestack_id` |
| `virtual_hub_name`, `virtual_hub_resource_group` | Parsed from the hub ID |
| `network_virtual_appliance_name`, `network_virtual_appliance_resource_group` | Parsed from the appliance ID |
| `firewall_is_in_the_rulestacks_resource_group`, `firewall_is_in_the_virtual_hubs_resource_group` | Placement checks |
| `public_ip_address_id_count`, `egress_nat_ip_address_id_count`, `uses_dedicated_egress_nat_addresses` | Address plumbing |
| `trusted_address_range_count`, `declares_trusted_ranges` | Trusted ranges |
| `dns_mode`, `uses_azure_dns`, `uses_custom_dns_servers`, `custom_dns_servers`, `custom_dns_server_count` | Name resolution |
| `destination_nat_rule_names`, `destination_nat_rule_count`, `destination_nat_frontend_ports`, `publishes_inbound_services` | **The inbound exposure surface** |
| `destination_nat_rules_without_a_backend`, `..._without_a_frontend`, `destination_nat_rules_are_all_complete` | Incomplete rules, **by name** |
| `takes_the_providers_default_billing_plan`, `takes_the_providers_default_marketplace_offer` | What was inherited |
| Eleven constants | The stop-sell billing default, the region coming from the rulestack, the five force-new fields, the Azure-assigned subnets, the appliance prerequisite, the lock-without-commit behavior, the uncommitted-policy trap, the hours-long writes, the DNAT id-versus-address asymmetry, where policy actually lives, and the skippable pre-create existence check |

---

## 🧠 Architecture Notes

**This module configures no policy.** Placement and plumbing only: which hub, which appliance, which addresses, how names resolve, what is published inbound. Every rule, prefix list, FQDN list and certificate lives on the rulestack. That division is operationally real — a rule change is a policy review on a different resource, a DNAT change is a network review here, and neither review sees the other half.

**The region is not yours to choose.** There is no `location` argument. The provider reads the referenced rulestack, normalizes its location and creates the firewall there. Because the rulestack's own location is force-new, correcting a region rebuilds both resources.

**Five fields are force-new, and two of them are the ones a reader coming from the Virtual Network variant will not expect.** `name`, `resource_group_name` and `marketplace_offer_id` are immutable in both variants. But here `network_profile.virtual_hub_id` and `network_profile.network_virtual_appliance_id` are immutable *inside an otherwise updatable block* — the Virtual Network variant's profile has no force-new fields at all. So a firewall cannot be moved to another hub, or re-pointed at another appliance, without a destroy and recreate the timeouts put at hours. The rest of the block — the public addresses, the egress addresses, the trusted ranges — updates in place.

**The appliance is a hard prerequisite in a different ARM provider.** `network_virtual_appliance_id` is required, and the appliance is a `Microsoft.Network/networkVirtualAppliances` record rather than a Cloud NGFW one. An identity granted everything this firewall needs may still be unable to create the thing this firewall requires, which is a permissions boundary worth resolving before a pipeline discovers it.

**Azure assigns the subnets, so there is no placement mistake to catch — only a value to read.** The Virtual Network variant takes `trusted_subnet_id` and `untrusted_subnet_id` as optional inputs and this module's sibling reports when one is missing. Here they are computed, along with `ip_of_trust_for_user_defined_routes`, and are emitted as outputs instead. A configuration ported from the other variant has two subnet IDs and nowhere to put them.

**Creating the firewall does not route anything to it.** `ip_of_trust_for_user_defined_routes` is the next hop, and applying the routes is a separate step outside this module. A firewall nothing routes to is indistinguishable, in plan and in portal, from a working one.

**The default billing plan is a withdrawn product.** Under the pinned provider line `plan_id` defaults to `panw-cloud-ngfw-payg`, which the provider's own documentation describes as *"defined as stop sell"*, kept as the default only *"to not break any existing resources"*; the next major line changes it to `panw-cngfw-payg`. This module leaves the argument unset and reports the inheritance rather than choosing, because a plan is a purchase and this suite's secure-by-default rule covers exposure, not spend. Since `plan_id` is not force-new, the eventual provider upgrade proposes an in-place change.

**Writes lock the rulestack and never commit it.** Create and update both take a lock on the referenced rulestack, so this firewall serializes against every other write to that rulestack for as long as the operation runs — up to three hours. Delete takes no lock. And because nothing here commits, policy edited through the rulestack modules is not in force until a commit happens outside Terraform. That failure is completely silent: there is no drift to detect, because Terraform's view of the rulestack is accurate — it is the enforcement that lags.

**`for_each` key stability on DNAT.** The provider models `destination_nat` as a list whose entries carry a `name`; this module keys it by that name, so adding or removing one rule never re-indexes the others. Renaming a key is a remove-and-add of that one rule.

**Nothing sensitive is read or emitted.** No credential passes through this module, so plan access here is not credential access.

---

## 🧱 Design Principles

| Concern | This module's default | Opt-out |
|---|---|---|
| Inbound exposure | **No DNAT rules** — `destination_nat` defaults to `{}`, so nothing is published | Add rules explicitly |
| Egress NAT addresses | **None** — egress shares the presented addresses | Supply `egress_nat_ip_address_ids` |
| Trusted ranges | **None declared** | Supply `trusted_address_ranges` |
| DNS | **Platform default** — `dns_settings` omitted entirely, so the provider's `ConflictsWith` stays active | Set `use_azure_dns` or `dns_servers`, never both |
| Billing plan | **Not chosen** — reported, not defaulted, because a plan is a purchase | Set `plan_id` |
| Marketplace offer | **Not chosen** — the provider's default applies | Set `marketplace_offer_id` |
| Tags | **None** | Supply `tags` |

- 🔴 **There is no safe empty call to offer**, because five things are required. Where this suite's secure-by-default rule cannot apply, the module compensates by validating thoroughly, naming the restrictive value in each error message, and emitting the consequential facts as outputs.
- **Report rather than refuse, where the intended topology is not visible from here.** Incomplete DNAT rules and an inherited billing plan are both emitted rather than rejected — the README shows the `check` blocks that make them local rules.
- **Mirror the provider where it is deliberately permissive.** `trusted_address_ranges` accepts both a CIDR and a bare address because the provider's validator is an either-or; narrowing it would reject legal input.

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the module with `?ref=v1.0.0` — never a branch. This is a **plan-only** workflow; a human applies from CI.

> ⚠️ Budget the wall-clock. A create can legitimately run for hours, and cancelling one leaves a firewall in Azure that is not in state.

---

## 🧪 Testing

What the offline gate covers:

- `terraform validate` — types, references, and **every one of the 23 validation rules**, when they are exercised against a root module.
- `terraform fmt -check` — formatting.
- **`terraform console` against a deliberately bad `.tfvars`** is the real proof harness for validation rules; `validate` on a *calling* configuration does not fire a module's own rules. Note Terraform **skips** a validation whose referenced variable already failed, so a short error list is not proof a rule is missing.

What only a real `plan` or `apply` can exercise:

- That the rulestack, hub, appliance and public addresses exist, and that the addresses are in the rulestack's region.
- That the appliance you passed is registered against the hub you passed — **nothing in the provider checks this.**
- The provider's `ConflictsWith` between `use_azure_dns` and `dns_servers`, and its `MaxItems` ceiling.
- Every computed value: the assigned subnets, the UDR address, the presented addresses, the Azure resolvers.
- Whether the rulestack has been committed. **Nothing offline or online, in Terraform, will tell you that.**

---

## 💬 Example Output

```
id                                  = "/subscriptions/.../resourceGroups/rg-wan-eastus/providers/PaloAltoNetworks.Cloudngfw/firewalls/fw-hub-eastus"
name                                = "fw-hub-eastus"
resource_group_name                 = "rg-wan-eastus"
rulestack_id                        = "/subscriptions/.../providers/PaloAltoNetworks.Cloudngfw/localRulestacks/rs-edge"
plan_id                             = "panw-cngfw-payg"
trusted_subnet_id                   = "/subscriptions/.../virtualNetworks/vhub-edge-eastus-vnet/subnets/trusted"
untrusted_subnet_id                 = "/subscriptions/.../virtualNetworks/vhub-edge-eastus-vnet/subnets/untrusted"
ip_of_trust_for_user_defined_routes = "10.100.0.68"
public_ip_addresses                 = ["20.51.###.###"]
egress_nat_ip_addresses             = ["20.51.###.###"]
rulestack_name                      = "rs-edge"
virtual_hub_name                    = "vhub-edge-eastus"
network_virtual_appliance_name       = "nva-edge-eastus"
dns_mode                            = "custom"
custom_dns_server_count             = 2
destination_nat_rule_names          = ["web-in"]
destination_nat_frontend_ports      = ["443"]
publishes_inbound_services          = true
destination_nat_rules_are_all_complete = true
takes_the_providers_default_billing_plan = false
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `Missing required argument: network_virtual_appliance_id` | The Virtual WAN model requires an appliance slot; the Virtual Network model has no equivalent | Create an `azurerm_palo_alto_virtual_network_appliance` against the hub first and pass its `id` |
| `AuthorizationFailed` creating the appliance, but not the firewall | The appliance is a `Microsoft.Network` resource; the firewall is a Cloud NGFW one | Grant `Microsoft.Network/networkVirtualAppliances/*` as well — one role set does not cover both |
| An unwanted replacement is planned for the whole firewall | A force-new field changed. Here that includes the **hub and appliance IDs**, not just name/RG/offer | Check which of the five changed; the hub and appliance cannot be repointed in place |
| `Unsupported argument: trusted_subnet_id` | Ported from the Virtual Network variant, where the subnets are inputs | Remove them — Azure assigns them here, and they come back as outputs |
| `Too many list items: dns_servers` | The provider's `MaxItems 2` ceiling | Supply at most two IPv4 resolvers |
| `ConflictsWith` error on `dns_settings` | Both `use_azure_dns` and `dns_servers` were set | Set exactly one |
| The firewall is created in the wrong region | The region came from the rulestack, not from the resource group | Point at a rulestack in the intended region; both will be rebuilt |
| A DNAT rule applies but forwards nothing | The provider requires neither endpoint block | Assert `destination_nat_rules_are_all_complete`; the two `..._without_a_*` outputs name the rule |
| `Invalid value` on a DNAT backend that looks like a valid IP resource | The backend wants a bare IPv4 **address**; the frontend wants a **Resource ID** | Swap them — the field name `public_ip_address` is misleading |
| The apply times out around 30 minutes in CI | The provider allows 3 hours; the CI job does not | Raise the CI timeout, not just the Terraform one. **Do not cancel a create** |
| Traffic is not being inspected, and everything looks healthy | Either nothing routes to the firewall, or the rulestack was never committed | Route to `ip_of_trust_for_user_defined_routes`, and commit the rulestack outside Terraform |
| A name with a leading dash is rejected despite matching the character rule | The provider checks the dash rule separately from its regex | Remove the leading or trailing dash |

---

## 🔗 Related Docs

- [`azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/palo_alto_next_generation_firewall_virtual_hub_local_rulestack)
- [`azurerm` provider registry](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
- Sibling modules: `terraform-azurerm-palo-alto-local-rulestack`, `terraform-azurerm-palo-alto-local-rulestack-rule`, `terraform-azurerm-palo-alto-local-rulestack-prefix-list`, `terraform-azurerm-palo-alto-local-rulestack-fqdn-list`, `terraform-azurerm-palo-alto-local-rulestack-certificate`, `terraform-azurerm-palo-alto-virtual-network-appliance`, `terraform-azurerm-palo-alto-next-generation-firewall-virtual-network-local-rulestack`, `terraform-azurerm-virtual-hub`, `terraform-azurerm-public-ip`
- This module's [`SCOPE.md`](./SCOPE.md)

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
