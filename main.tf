locals {
  name_trimmed                = trimspace(var.name)
  resource_group_name_trimmed = trimspace(var.resource_group_name)
  rulestack_id_trimmed        = trimspace(var.rulestack_id)

  virtual_hub_id_trimmed               = trimspace(var.network_profile.virtual_hub_id)
  network_virtual_appliance_id_trimmed = trimspace(var.network_profile.network_virtual_appliance_id)

  # All three referenced ID shapes -- a local rulestack, a virtual hub and a network virtual appliance --
  # carry the same segment count, so the resource group sits at index 4 and the leaf name at index 8 for
  # each of them. The indices are verified per ID shape rather than assumed, because element() wraps
  # rather than failing: a wrong index yields a plausible-looking constant that still validates.
  rulestack_segments = split("/", local.rulestack_id_trimmed)
  hub_segments       = split("/", local.virtual_hub_id_trimmed)
  appliance_segments = split("/", local.network_virtual_appliance_id_trimmed)

  rulestack_resource_group = element(local.rulestack_segments, 4)
  rulestack_name           = element(local.rulestack_segments, 8)

  virtual_hub_resource_group = element(local.hub_segments, 4)
  virtual_hub_name           = element(local.hub_segments, 8)

  appliance_resource_group       = element(local.appliance_segments, 4)
  network_virtual_appliance_name = element(local.appliance_segments, 8)

  rulestack_path_within_the_subscription = format(
    "/resourceGroups/%s/providers/PaloAltoNetworks.Cloudngfw/localRulestacks/%s",
    local.rulestack_resource_group,
    local.rulestack_name,
  )

  firewall_is_in_the_rulestacks_resource_group   = lower(local.resource_group_name_trimmed) == lower(local.rulestack_resource_group)
  firewall_is_in_the_virtual_hubs_resource_group = lower(local.resource_group_name_trimmed) == lower(local.virtual_hub_resource_group)

  public_ip_address_ids     = var.network_profile.public_ip_address_ids
  egress_nat_ip_address_ids = coalesce(var.network_profile.egress_nat_ip_address_ids, [])
  trusted_address_ranges    = coalesce(var.network_profile.trusted_address_ranges, [])

  public_ip_address_id_count     = length(local.public_ip_address_ids)
  egress_nat_ip_address_id_count = length(local.egress_nat_ip_address_ids)
  trusted_address_range_count    = length(local.trusted_address_ranges)

  uses_dedicated_egress_nat_addresses = local.egress_nat_ip_address_id_count > 0
  declares_trusted_ranges             = local.trusted_address_range_count > 0

  # Both dns_settings fields are deliberately left null by default so the provider's ConflictsWith stays
  # active; that means the "unset" case has to be read from the variable being null, not from a default.
  uses_azure_dns          = var.dns_settings == null ? false : coalesce(var.dns_settings.use_azure_dns, false)
  custom_dns_servers      = var.dns_settings == null ? [] : coalesce(var.dns_settings.dns_servers, [])
  custom_dns_server_count = length(local.custom_dns_servers)
  uses_custom_dns_servers = local.custom_dns_server_count > 0

  dns_mode = local.uses_azure_dns ? "azure" : (local.uses_custom_dns_servers ? "custom" : "platform-default")

  destination_nat_rule_names     = sort(keys(var.destination_nat))
  destination_nat_rule_count     = length(var.destination_nat)
  publishes_inbound_services     = local.destination_nat_rule_count > 0
  destination_nat_frontend_ports = sort([for k in local.destination_nat_rule_names : tostring(var.destination_nat[k].frontend_config.port) if var.destination_nat[k].frontend_config != null])

  destination_nat_rules_without_a_backend  = sort([for k, v in var.destination_nat : k if v.backend_config == null])
  destination_nat_rules_without_a_frontend = sort([for k, v in var.destination_nat : k if v.frontend_config == null])

  destination_nat_rules_are_all_complete = length(local.destination_nat_rules_without_a_backend) == 0 && length(local.destination_nat_rules_without_a_frontend) == 0

  takes_the_providers_default_billing_plan      = var.plan_id == null
  takes_the_providers_default_marketplace_offer = var.marketplace_offer_id == null
}

resource "azurerm_palo_alto_next_generation_firewall_virtual_hub_local_rulestack" "this" {
  name                = local.name_trimmed
  resource_group_name = local.resource_group_name_trimmed
  rulestack_id        = local.rulestack_id_trimmed

  marketplace_offer_id = var.marketplace_offer_id
  plan_id              = var.plan_id

  network_profile {
    virtual_hub_id               = local.virtual_hub_id_trimmed
    network_virtual_appliance_id = local.network_virtual_appliance_id_trimmed
    public_ip_address_ids        = local.public_ip_address_ids

    egress_nat_ip_address_ids = local.egress_nat_ip_address_id_count > 0 ? local.egress_nat_ip_address_ids : null
    trusted_address_ranges    = local.trusted_address_range_count > 0 ? local.trusted_address_ranges : null
  }

  dynamic "dns_settings" {
    for_each = var.dns_settings == null ? [] : [var.dns_settings]

    content {
      use_azure_dns = try(dns_settings.value.use_azure_dns, null)
      dns_servers   = try(dns_settings.value.dns_servers, null)
    }
  }

  dynamic "destination_nat" {
    for_each = var.destination_nat

    content {
      name     = destination_nat.key
      protocol = destination_nat.value.protocol

      dynamic "frontend_config" {
        for_each = try(destination_nat.value.frontend_config, null) == null ? [] : [destination_nat.value.frontend_config]

        content {
          public_ip_address_id = frontend_config.value.public_ip_address_id
          port                 = frontend_config.value.port
        }
      }

      dynamic "backend_config" {
        for_each = try(destination_nat.value.backend_config, null) == null ? [] : [destination_nat.value.backend_config]

        content {
          public_ip_address = backend_config.value.public_ip_address
          port              = backend_config.value.port
        }
      }
    }
  }

  tags = var.tags

  dynamic "timeouts" {
    for_each = length([for v in values(var.timeouts) : v if v != null]) > 0 ? [var.timeouts] : []

    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
