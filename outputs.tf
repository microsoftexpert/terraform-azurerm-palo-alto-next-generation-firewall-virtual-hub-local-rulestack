output "id" {
  description = "The Resource ID of the Next Generation Firewall. Emitted first, per this suite's convention."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.id
}

output "name" {
  description = "The firewall's name, as applied."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.name
}

output "resource_group_name" {
  description = "The resource group holding the firewall record. Note this is not necessarily the hub's resource group."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.resource_group_name
}

output "rulestack_id" {
  description = "The Resource ID of the local rulestack this firewall enforces. Changing it swaps the firewall's entire policy in place -- it is not force-new."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.rulestack_id
}

output "marketplace_offer_id" {
  description = "The Marketplace offer as applied, including the provider's default when the argument was left unset."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.marketplace_offer_id
}

output "plan_id" {
  description = "The billing plan as applied, including the provider's default when the argument was left unset. Read `the_default_billing_plan_is_stop_sell_under_this_provider_line` before relying on the default."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.plan_id
}

output "tags" {
  description = "The tags as applied."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.tags
}

output "virtual_hub_id" {
  description = "The Virtual WAN hub the firewall serves, as applied. Force-new: it cannot be changed without destroying the firewall."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.network_profile[0].virtual_hub_id
}

output "network_virtual_appliance_id" {
  description = "The network virtual appliance slot this firewall occupies, as applied. Force-new, and a hard prerequisite -- the appliance must exist before the firewall can be created."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.network_profile[0].network_virtual_appliance_id
}

output "trusted_subnet_id" {
  description = "The trusted subnet Azure assigned inside the hub. COMPUTED -- unlike the Virtual Network deployment model, this is not something the caller chooses, and it is unknown until after an apply."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.network_profile[0].trusted_subnet_id
}

output "untrusted_subnet_id" {
  description = "The untrusted subnet Azure assigned inside the hub. COMPUTED, for the same reason as the trusted subnet."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.network_profile[0].untrusted_subnet_id
}

output "ip_of_trust_for_user_defined_routes" {
  description = "The address user-defined routes should point at to send traffic through this firewall. COMPUTED, and the single most operationally important value this module emits -- routing traffic to the firewall is a separate step this module does not perform."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.network_profile[0].ip_of_trust_for_user_defined_routes
}

output "public_ip_addresses" {
  description = "The public IP addresses the firewall presents, as reported by Azure. COMPUTED -- the addresses themselves, where the input took their Resource IDs."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.network_profile[0].public_ip_addresses
}

output "egress_nat_ip_addresses" {
  description = "The addresses used for outbound SNAT, as reported by Azure. COMPUTED. Empty when no dedicated egress addresses were supplied."
  value       = azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.network_profile[0].egress_nat_ip_addresses
}

output "azure_dns_servers" {
  description = "The resolver addresses Azure assigned when `use_azure_dns` is set. COMPUTED, and empty otherwise."
  value       = try(azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack.this.dns_settings[0].azure_dns_servers, [])
}

output "rulestack_name" {
  description = "The rulestack's name, parsed from `rulestack_id`."
  value       = local.rulestack_name
}

output "rulestack_resource_group" {
  description = "The rulestack's resource group, parsed from `rulestack_id`. This is also the region the firewall lands in, since the provider reads the rulestack's location."
  value       = local.rulestack_resource_group
}

output "rulestack_path_within_the_subscription" {
  description = "The rulestack's path below its subscription, in the comparable form this family's modules share, for cross-module assertions that must not depend on a subscription ID."
  value       = local.rulestack_path_within_the_subscription
}

output "firewall_is_in_the_rulestacks_resource_group" {
  description = "Whether the firewall and its rulestack share a resource group. Not required, and worth asserting where a naming or billing convention assumes it."
  value       = local.firewall_is_in_the_rulestacks_resource_group
}

output "virtual_hub_name" {
  description = "The virtual hub's name, parsed from `network_profile.virtual_hub_id`."
  value       = local.virtual_hub_name
}

output "virtual_hub_resource_group" {
  description = "The virtual hub's resource group, parsed from its Resource ID."
  value       = local.virtual_hub_resource_group
}

output "network_virtual_appliance_name" {
  description = "The appliance's name, parsed from `network_profile.network_virtual_appliance_id`."
  value       = local.network_virtual_appliance_name
}

output "network_virtual_appliance_resource_group" {
  description = "The appliance's resource group, parsed from its Resource ID. The appliance resource derives its own resource group from the hub, so this normally matches `virtual_hub_resource_group`."
  value       = local.appliance_resource_group
}

output "firewall_is_in_the_virtual_hubs_resource_group" {
  description = "Whether the firewall record sits in the same resource group as the hub it serves. It need not, and the appliance always does, so a false value here means the firewall is separated from both."
  value       = local.firewall_is_in_the_virtual_hubs_resource_group
}

output "public_ip_address_id_count" {
  description = "How many public IP Resource IDs were supplied."
  value       = local.public_ip_address_id_count
}

output "egress_nat_ip_address_id_count" {
  description = "How many dedicated egress NAT addresses were supplied."
  value       = local.egress_nat_ip_address_id_count
}

output "uses_dedicated_egress_nat_addresses" {
  description = "Whether outbound SNAT uses dedicated addresses. When false, egress shares the presented public addresses, which makes outbound traffic indistinguishable from inbound at the address level."
  value       = local.uses_dedicated_egress_nat_addresses
}

output "trusted_address_range_count" {
  description = "How many trusted address ranges were declared."
  value       = local.trusted_address_range_count
}

output "declares_trusted_ranges" {
  description = "Whether any trusted address ranges were declared."
  value       = local.declares_trusted_ranges
}

output "dns_mode" {
  description = "How the firewall resolves names: `azure`, `custom`, or `platform-default` when `dns_settings` was omitted entirely."
  value       = local.dns_mode
}

output "uses_azure_dns" {
  description = "Whether the Azure-provided resolver is used."
  value       = local.uses_azure_dns
}

output "uses_custom_dns_servers" {
  description = "Whether custom resolvers were supplied. Mutually exclusive with `uses_azure_dns`, enforced by the provider."
  value       = local.uses_custom_dns_servers
}

output "custom_dns_servers" {
  description = "The custom resolver addresses supplied, at most two."
  value       = local.custom_dns_servers
}

output "custom_dns_server_count" {
  description = "How many custom resolvers were supplied. The provider's ceiling is two."
  value       = local.custom_dns_server_count
}

output "destination_nat_rule_names" {
  description = "The names of the inbound DNAT rules, sorted. This is the firewall's published inbound surface."
  value       = local.destination_nat_rule_names
}

output "destination_nat_rule_count" {
  description = "How many inbound DNAT rules are defined."
  value       = local.destination_nat_rule_count
}

output "destination_nat_frontend_ports" {
  description = "The frontend ports published, sorted, for rules that declare a frontend. Sorted as strings, so this is for review and assertion rather than arithmetic."
  value       = local.destination_nat_frontend_ports
}

output "publishes_inbound_services" {
  description = "Whether the firewall publishes anything inbound at all. A `check` block asserting this is false is a cheap guard for an egress-only deployment."
  value       = local.publishes_inbound_services
}

output "destination_nat_rules_without_a_backend" {
  description = "DNAT rules that declare no backend, BY NAME. Such a rule applies cleanly and forwards nowhere -- the provider requires neither endpoint block."
  value       = local.destination_nat_rules_without_a_backend
}

output "destination_nat_rules_without_a_frontend" {
  description = "DNAT rules that declare no frontend, BY NAME. Such a rule applies cleanly and is never reachable."
  value       = local.destination_nat_rules_without_a_frontend
}

output "destination_nat_rules_are_all_complete" {
  description = "Whether every DNAT rule declares both a frontend and a backend. False means at least one rule silently does nothing; the two lists above say which."
  value       = local.destination_nat_rules_are_all_complete
}

output "takes_the_providers_default_billing_plan" {
  description = "Whether `plan_id` was left unset, so the provider's version-dependent default applies. Read the constant below before leaving it so."
  value       = local.takes_the_providers_default_billing_plan
}

output "takes_the_providers_default_marketplace_offer" {
  description = "Whether `marketplace_offer_id` was left unset, so the provider's default offer applies."
  value       = local.takes_the_providers_default_marketplace_offer
}

output "the_default_billing_plan_is_stop_sell_under_this_provider_line" {
  description = <<-EOT
    Always true, and it costs money. Under the pinned provider line the default `plan_id` is
    `panw-cloud-ngfw-payg`, which the provider's own documentation describes as "defined as stop sell",
    retained as the default only "to not break any existing resources". The next major provider line
    changes the default to `panw-cngfw-payg`.

    Emitted as a constant because the consequence is a billing arrangement, and nothing in a plan, a
    state file or an error message reveals that the plan taken by default is one the vendor no longer
    sells. `plan_id` is not force-new, so the eventual provider upgrade proposes an in-place change.
  EOT
  value       = true
}

output "the_firewall_takes_its_region_from_the_rulestack" {
  description = <<-EOT
    Always true. This resource has no `location` argument at all: the provider reads the referenced
    rulestack, normalizes its location and creates the firewall there.

    Emitted as a constant because the absence of an argument is invisible. A caller who expects to place
    this firewall by region will look for a `location` input, not find one, and have no indication that
    the rulestack decided for them -- and the rulestack's own location is force-new, so correcting the
    region rebuilds both resources.
  EOT
  value       = true
}

output "the_hub_and_appliance_references_are_force_new" {
  description = <<-EOT
    Always true, and it is the main structural difference from the Virtual Network deployment model.
    Within `network_profile`, both `virtual_hub_id` and `network_virtual_appliance_id` are force-new,
    while the rest of the block updates in place.

    Emitted as a constant because the Virtual Network variant's network profile has NO force-new fields,
    so this deployment model has five immutable fields where its counterpart has three -- and a schema
    summary shows the block as updatable either way. Moving a firewall to another hub, or onto another
    appliance, destroys and recreates it, which the timeouts put at hours.
  EOT
  value       = true
}

output "the_subnets_are_assigned_by_azure_not_chosen" {
  description = <<-EOT
    Always true. `trusted_subnet_id`, `untrusted_subnet_id` and `ip_of_trust_for_user_defined_routes` are
    all computed on this resource: Azure allocates them inside the hub.

    Emitted as a constant because the Virtual Network deployment model takes the two subnets as optional
    INPUTS, so a configuration ported from it has nowhere to put them and no error explains why. It also
    inverts the review question: there is no placement mistake to catch here, only a post-apply value to
    read -- which is why they are emitted as outputs instead.
  EOT
  value       = true
}

output "requires_a_network_virtual_appliance_created_separately" {
  description = <<-EOT
    Always true. `network_profile.network_virtual_appliance_id` is required, so this firewall cannot exist
    until an appliance slot is registered against the hub -- a separate resource, and a separate module.

    Emitted as a constant because that prerequisite is a different ARM provider. The appliance is a
    `Microsoft.Network/networkVirtualAppliances` record, not a Cloud NGFW one, so an identity granted
    everything this firewall needs still cannot create the thing this firewall requires. The Virtual
    Network deployment model has no equivalent prerequisite.
  EOT
  value       = true
}

output "create_and_update_lock_the_rulestack_but_delete_does_not" {
  description = <<-EOT
    Always true, verified per CRUD function. Create and update both take a lock on the referenced
    rulestack; delete takes no lock; none of the three commits it.

    Emitted as a constant because both halves are invisible and each causes a different confusion. The
    lock serializes this firewall against every other write to the same rulestack, so unrelated applies
    queue behind it for as long as the write takes. And because nothing commits, policy edited through the
    rulestack modules is not in force until a commit happens outside Terraform.
  EOT
  value       = true
}

output "nothing_here_reports_whether_the_rulestack_has_been_committed" {
  description = <<-EOT
    Always true. A rulestack's rules, prefix lists, FQDN lists and certificates take effect only after the
    rulestack is committed, and no resource in this family performs that commit.

    Emitted as a constant because the failure is completely silent: the firewall applies, reports healthy,
    and enforces the last committed policy rather than the one in the configuration. There is no drift to
    detect, because Terraform's view of the rulestack is accurate -- it is the enforcement that lags.
  EOT
  value       = true
}

output "this_resource_is_slow_by_design" {
  description = <<-EOT
    Always true. The provider allows 3 hours for create, 3 hours for update and 2 hours for delete,
    against 5 minutes for read -- an order of magnitude beyond every other resource in this family, whose
    writes are 30 minutes.

    Emitted as a constant because the number is a provider default that no plan displays, and the usual
    reaction to a 40-minute apply is to cancel it. A cancelled create leaves a firewall that exists in
    Azure and not in state.
  EOT
  value       = true
}

output "a_dnat_frontend_takes_an_id_and_a_backend_takes_an_address" {
  description = <<-EOT
    Always true. A DNAT rule's frontend takes a Public IP RESOURCE ID; its backend takes a bare IPv4
    ADDRESS, under a field the provider names `public_ip_address` even though it normally holds a private
    one.

    Emitted as a constant because the field names invite exactly the wrong swap, and the provider requires
    neither block -- so an incomplete rule applies cleanly and forwards nothing. This module reports the
    incomplete rules by name rather than refusing them.
  EOT
  value       = true
}

output "policy_lives_entirely_on_the_rulestack" {
  description = <<-EOT
    Always true. This module configures placement and plumbing -- which hub, which appliance, which
    addresses, how names resolve, what is published inbound. It configures no policy whatsoever.

    Emitted as a constant because it is the single most useful thing to know when reading this module, and
    the resource's own name conceals it: a firewall named after a rulestack contains none of its rules. A
    rule change is a policy review on a different resource; a DNAT change is a network review here; and
    neither review sees the other half.
  EOT
  value       = true
}

output "the_existence_check_can_be_disabled_by_a_provider_feature" {
  description = <<-EOT
    Always true. The create performs a pre-flight read and refuses to adopt an existing firewall -- unless the
    caller sets the provider feature that skips that check and allows overwriting existing resources, in which
    case the create proceeds against whatever is already there.

    Emitted as a constant because the behavior is decided in the CALLER's provider block, which no module can
    see, and because the consequence is specific to a resource like this one: a firewall silently adopted
    rather than created keeps enforcing the policy it already had, and the plan that adopted it shows a
    successful create. The check is on by default, and this module recommends leaving it on.
  EOT
  value       = true
}

output "the_billing_cycle_is_hardcoded_to_monthly_by_the_provider" {
  description = <<-EOT
    Always true, and it costs money in a way no argument controls. The provider writes a MONTHLY billing cycle
    into the create payload for every firewall in this family; it is not an argument and cannot be changed.
    `plan_id` selects the PLAN, not the CYCLE.

    Emitted as a constant because the distinction is invisible: a caller reading `plan_id` reasonably assumes
    it governs how they are billed, and the cycle is decided for them. Verified across all six firewall
    resources in the provider source, so this is a family-wide fact rather than a quirk of this variant.
  EOT
  value       = true
}
