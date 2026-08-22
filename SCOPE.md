# SCOPE — `terraform-azurerm-palo-alto-next-generation-firewall-virtual-hub-local-rulestack`

Authored alongside the `.tf` files. **A scaffold `SCOPE.md` existed for this module and was replaced; its
defects are recorded in *Design decisions* rather than quietly overwritten** — it is the sort of document
that gets believed.

## Design intent

This is the Virtual WAN half of the resource the rest of the `palo_alto` family exists for. A rulestack, its
rules, its address and domain objects and its outbound certificates inspect no traffic at all until a
firewall references the rulestack — and this module is that reference, for the Virtual WAN deployment model
with Azure-native policy.

It carries **no policy of its own**. What it controls is placement and plumbing: which hub, which appliance
slot, which public addresses, how names resolve, and what is published inbound through destination NAT. That
division matters operationally, because a rule change is a policy review and a DNAT change is a network
review, and neither review sees the other half.

What separates it from its Virtual Network twin is not the policy model but the topology: it **requires an
appliance slot that a different ARM provider owns**, and it does **not choose its own subnets**.

## In scope

| Resource | Cardinality |
|---|---|
| `azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack` | single (`this`) |

## Out of scope / consumed by id

| Resource | Why |
|---|---|
| `azurerm_palo_alto_local_rulestack` | The policy this firewall enforces, consumed by `id` — **and the source of the firewall's REGION.** Authored as `terraform-azurerm-palo-alto-local-rulestack` |
| The rulestack's rules, prefix lists, FQDN lists, certificates and outbound associations | All policy. None of it is configurable from here; all six are authored modules |
| `azurerm_palo_alto_virtual_network_appliance` | **The hard prerequisite.** Consumed by `id`, required and force-new. Authored as `terraform-azurerm-palo-alto-virtual-network-appliance` — and note it is a `Microsoft.Network/networkVirtualAppliances` resource rather than a Cloud NGFW one, so creating it needs a permission set this firewall's own does not include |
| `azurerm_virtual_hub` and `azurerm_virtual_wan` | Consumed by `id`. The firewall is deployed into the hub and creates neither |
| `azurerm_public_ip` | Consumed by `id`, for the presented addresses, the egress NAT addresses and any DNAT frontend. Never created here |
| The trusted and untrusted subnets | **Not consumed at all.** Azure assigns them inside the hub and the provider reads them back as computed values. The Virtual Network variant takes them as optional inputs |
| `azurerm_palo_alto_next_generation_firewall_virtual_network_local_rulestack` | The Virtual Network counterpart. **Not a clone** — a normalized source diff leaves 96 differing lines. Authored as `terraform-azurerm-palo-alto-next-generation-firewall-virtual-network-local-rulestack` |
| The four `*_panorama` and `*_strata_cloud_manager` firewalls | The other two policy-management models. A firewall picks exactly one, and those two never touch a rulestack. **The Virtual WAN Panorama variant is authored as `terraform-azurerm-palo-alto-next-generation-firewall-virtual-hub-panorama`** — the same hub, appliance and network profile as this module, but with a `location` argument, six force-new fields, and no locks or commits at all. **The Virtual Network Panorama variant is authored too**, as `terraform-azurerm-palo-alto-next-generation-firewall-virtual-network-panorama`, which closes the Panorama pair. **The Virtual Network Strata Cloud Manager variant is authored too**, as `terraform-azurerm-palo-alto-next-generation-firewall-virtual-network-strata-cloud-manager`. **ALL SIX FIREWALL RESOURCES ARE NOW MODULES IN THIS LIBRARY**, so this family is complete |
| Route tables and user-defined routes | **The step that actually sends traffic to this firewall.** This module emits the next-hop address and applies no routes |
| The rulestack **commit** | A separate operation this resource never performs. A firewall consumes policy rather than changing it |
| `azurerm_resource_group` | Never created by a leaf module |

## Consumes

| Input | Type | Source module |
|---|---|---|
| `name` | `string` | the caller. **Force-new** |
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` → `name`. **Force-new** via `commonschema` |
| `rulestack_id` | `string` | `terraform-azurerm-palo-alto-local-rulestack` → `id`. **Not force-new**, and it sets the region |
| `network_profile.virtual_hub_id` | `string` | `terraform-azurerm-virtual-hub` → `id`. **Required and force-new** |
| `network_profile.network_virtual_appliance_id` | `string` | `terraform-azurerm-palo-alto-virtual-network-appliance` → `id`. **Required and force-new** |
| `network_profile.public_ip_address_ids` | `list(string)` | `terraform-azurerm-public-ip` → `id`. **Required** |
| `network_profile.egress_nat_ip_address_ids` | `list(string)` | `terraform-azurerm-public-ip` → `id` |
| `dns_settings` | `object` | the caller |
| `destination_nat` | `map(object)` | the caller, plus `terraform-azurerm-public-ip` for each frontend |
| `marketplace_offer_id`, `plan_id` | `string` | the caller. **Read the `plan_id` note** |
| `tags`, `timeouts` | — | the caller |

> There is deliberately no `location` input, because the resource has none: the provider reads the rulestack
> and creates the firewall in its region.
>
> There are deliberately no subnet inputs either, because this deployment model has none: Azure assigns both
> subnets inside the hub.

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

- 🔴 **The scaffold claimed "Network Contributor on the target resource group", and that is wrong here too.**
  The firewall is a `PaloAltoNetworks.Cloudngfw` resource, not a `Microsoft.Network` one, so Network
  Contributor grants nothing on `firewalls/*`.
- 🔴 **But this deployment model splits across TWO permission sets, which the Virtual Network one does not.**
  The required appliance is a `Microsoft.Network/networkVirtualAppliances` resource, so an identity granted
  everything this firewall needs may still be unable to create the thing this firewall requires. Resolve
  that boundary before a pipeline discovers it.
- ⚠️ **This permission decides what a firewall enforces.** `rulestack_id` is not force-new, so whoever can
  update this resource can swap the firewall's entire policy in place, in one apply, without touching a rule.
- **No credential is read or emitted.** Plan access here is not credential access.

## Azure Prerequisites

- A **Cloud NGFW by Palo Alto Networks** Marketplace subscription, and the `PaloAltoNetworks.Cloudngfw`
  resource provider registered.
- An existing local rulestack. **Its region is the firewall's region.**
- A **Virtual WAN and a virtual hub**, and an **appliance slot registered against that hub** — required and
  force-new, and created with different permissions.
- At least one existing Public IP, in the rulestack's region.
- A billing plan chosen deliberately — see *Provider gotchas*.
- Rules on the rulestack **and a commit**, for the firewall to enforce anything.
- **User-defined routes pointing at the firewall's trust address**, or nothing reaches it.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | The firewall's Resource ID | state, downstream references |
| `name`, `resource_group_name`, `rulestack_id`, `marketplace_offer_id`, `plan_id`, `tags` | As applied | compositions |
| `virtual_hub_id`, `network_virtual_appliance_id` | The two force-new references, as applied | cross-module assertions |
| `trusted_subnet_id`, `untrusted_subnet_id` | **Computed** — the subnets Azure assigned | review |
| `ip_of_trust_for_user_defined_routes` | **Computed** — the next hop for routing traffic here | route tables |
| `public_ip_addresses`, `egress_nat_ip_addresses`, `azure_dns_servers` | **Computed** — the addresses themselves | review |
| `rulestack_name`, `rulestack_resource_group`, `rulestack_path_within_the_subscription` | Parsed from the rulestack ID | naming, cross-module assertions |
| `virtual_hub_name`, `virtual_hub_resource_group` | Parsed from the hub ID | naming |
| `network_virtual_appliance_name`, `network_virtual_appliance_resource_group` | Parsed from the appliance ID | naming |
| `firewall_is_in_the_rulestacks_resource_group`, `firewall_is_in_the_virtual_hubs_resource_group` | Placement checks | review |
| `public_ip_address_id_count`, `egress_nat_ip_address_id_count`, `uses_dedicated_egress_nat_addresses` | Address plumbing | review |
| `trusted_address_range_count`, `declares_trusted_ranges` | Trusted ranges | review |
| `dns_mode`, `uses_azure_dns`, `uses_custom_dns_servers`, `custom_dns_servers`, `custom_dns_server_count` | Name resolution | review |
| `destination_nat_rule_names`, `destination_nat_rule_count`, `destination_nat_frontend_ports` | **The inbound exposure surface** | `check` blocks |
| `publishes_inbound_services` | Any inbound exposure at all | `check` blocks |
| `destination_nat_rules_without_a_backend`, `..._without_a_frontend`, `destination_nat_rules_are_all_complete` | Incomplete rules, by name | `check` blocks |
| `takes_the_providers_default_billing_plan`, `takes_the_providers_default_marketplace_offer` | What was inherited | `check` blocks |
| Eleven constants | The stop-sell billing default, the region coming from the rulestack, the two force-new profile references, the Azure-assigned subnets, the appliance prerequisite, the lock-but-never-commit behavior, the uncommitted-policy trap, the hours-long timeouts, the DNAT id-versus-address asymmetry, where policy actually lives, and the skippable pre-create existence check | runbooks and reviews |

**55 outputs: 7 passthrough, 36 derived, 12 constant.** Nothing emitted is sensitive.

## Provider gotchas

- 🔴 **FIVE FORCE-NEW FIELDS, WHERE THE VIRTUAL NETWORK VARIANT HAS THREE.** `name`, `resource_group_name`
  and `marketplace_offer_id` in both — plus, here only, `network_profile.virtual_hub_id` and
  `network_profile.network_virtual_appliance_id`. Those two are immutable *inside an otherwise updatable
  block*: the rest of the profile changes in place. The Virtual Network variant's profile has **no**
  force-new fields at all, so a reader arriving from it undercounts by two.
- 🔴 **`network_virtual_appliance_id` IS REQUIRED**, and it points at a `Microsoft.Network` resource. This
  firewall cannot be created until that appliance exists.
- 🔴 **THE TWO SUBNETS AND THE UDR ADDRESS ARE COMPUTED.** `trusted_subnet_id`, `untrusted_subnet_id` and
  `ip_of_trust_for_user_defined_routes` are all assigned by Azure inside the hub. Nothing chooses them, and
  they are unknown until after an apply.
- 🔴 **THE DEFAULT `plan_id` IS A STOP-SELL PLAN UNDER THE PINNED PROVIDER LINE.** The provider's own
  documentation: the former `plan_id` `panw-cloud-ngfw-payg` *"is defined as stop sell, but has been set as
  the default to not break any existing resources"*. The next major provider line changes the default to
  `panw-cngfw-payg`. An empty call therefore takes a withdrawn plan, and a later provider upgrade proposes
  an in-place change — `plan_id` is not force-new.
- 🔴 **THERE IS NO `location` ARGUMENT.** The provider reads the rulestack, normalizes its location and
  creates the firewall there. The rulestack's location is itself force-new, so moving regions rebuilds both.
- 🔴 **CREATE AND UPDATE ALLOW 3 HOURS, DELETE 2 HOURS**, against 5 minutes for read — verified per CRUD
  function, and identical to the Virtual Network variant's.
- **Create and update lock the rulestack; delete takes no lock. Nothing here commits.** Verified per CRUD
  function rather than inherited from the sibling — this is the first pair of resources in this family to
  share a lock and commit profile, and nine earlier ones did not.
- ⚠️ **`dns_servers` has a `MaxItems` of TWO**, which the argument's type does not reveal, and each entry
  must be a bare IPv4 address.
- ⚠️ **`use_azure_dns` and `dns_servers` conflict**, provider-enforced.
- ⚠️ **A DNAT frontend takes a Public IP Resource ID; a backend takes a bare IPv4 address** — under a field
  named `public_ip_address` that normally holds a private one. The provider requires neither block, so an
  incomplete rule applies and does nothing.
- ⚠️ **`trusted_address_ranges` accepts a CIDR block OR a bare IPv4 address**, unlike the sibling prefix list
  resource, which rejects the bare form.
- ⚠️ **The name validator checks the leading and trailing dash SEPARATELY from its character regex**, which
  does permit one. Restating only the regex lets a name through that the provider then rejects. The
  implementation is shared by six names across this family, and its regex is borrowed from Azure's
  resource-group rule — the provider's own source comment says so.
- **`tags` exist here** — rare in this family, where only the two firewalls and the rule expose them.

## Design decisions

- **The scaffold's two headline claims were both checked again, and both were wrong.** It asserted
  *"Secure by default: the empty call yields the hardened resource"* — there is no empty call at all, since
  `name`, `resource_group_name`, `rulestack_id` and `network_profile` are every one required, and the profile
  itself requires a hub, an appliance and at least one address. And it asserted *"Network Contributor on the
  target resource group"*, which grants nothing on `PaloAltoNetworks.Cloudngfw/firewalls`. It also listed a
  prerequisite naming a region, for a resource that has no location argument. Unlike the two preceding
  scaffolds in this family, this one did **not** carry duplicated section headers.
- **Do not choose a billing plan.** A plan is a purchase, and this suite's secure-by-default rule covers
  exposure rather than spend — the same boundary that leaves the rulestack's paid threat-prevention engines
  undefaulted. `plan_id` is left unset so the provider's own default applies, and the inheritance is emitted
  so it can be asserted against. Defaulting it here would also freeze a v4-line value into a module the
  library intends to migrate.
- **Both `dns_settings` fields default to unset**, because the provider's `ConflictsWith` is evaluated
  against configuration presence: a module default on either would satisfy it unconditionally and disable
  the constraint.
- **`destination_nat` is keyed by name rather than a list.** The provider models it as a list whose entries
  carry a `name`; keying on that name means adding or removing a rule never re-indexes the others.
- **Restate a separately-checked constraint separately.** The provider's name validator runs a character
  regex *and* an independent leading/trailing-dash test. Mirroring only the regex would produce a module
  that accepts `-fw-edge` and then fails hours into a create, so the dash rule is its own validation, with
  an error message that says why it is not simply part of the pattern.
- **Emit the computed values rather than pretending to control them.** Where the Virtual Network variant
  reports a *missing* subnet as a placement mistake, there is no mistake to catch here — so the assigned
  subnets and the UDR address are emitted as outputs, and the fact that Azure assigns them is emitted as a
  constant so a reader porting a configuration understands why their inputs vanished.
- **Report what the provider leaves optional and reality does not.** Incomplete DNAT rules apply cleanly and
  forward nothing, which is invisible in a plan. They are emitted by name rather than refused, because the
  intended topology is not visible from here — and the README shows the `check` blocks that make them rules
  locally.
- **Mirror the provider where it is deliberately permissive.** `trusted_address_ranges` takes both a CIDR and
  a bare address because the provider's validator is an either-or; narrowing it would reject legal input.
- **Emit the exposure surface, not just the configuration.** Which ports are published, which rules forward
  nowhere, whether anything is published at all. A firewall's plumbing mistakes are quiet, and a reviewer
  reading a `destination_nat` map cannot see them at a glance.
- **Name the routing step this module does not perform.** Creating the firewall routes nothing to it. The
  next-hop address is emitted, the omission is described in *Architecture Notes*, and the end-to-end example
  says plainly that a firewall in that state applies cleanly and inspects nothing.
- **State plainly that policy lives elsewhere.** This module switches on everything the rulestack modules
  built and configures none of it, which is the single most useful thing to know when reading it.
