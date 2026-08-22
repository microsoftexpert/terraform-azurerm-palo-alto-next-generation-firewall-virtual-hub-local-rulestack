variable "name" {
  type        = string
  description = <<-EOT
    The name of the Next Generation Firewall. REQUIRED and FORCE-NEW.

    THIS DEPLOYMENT MODEL HAS FIVE FORCE-NEW FIELDS, not the three the Virtual Network variant has.
    Alongside this one: `resource_group_name`, `marketplace_offer_id`, and -- unique to this variant --
    BOTH `network_profile.virtual_hub_id` AND `network_profile.network_virtual_appliance_id`. The Virtual
    Network variant's network profile has no force-new fields at all, so a reader arriving from it will
    undercount by two.

    Note what is NOT force-new: `rulestack_id` can be repointed in place, so a firewall's entire policy
    can be swapped without rebuilding it.

    The provider validates this with the same function it uses for the rulestack, its rules, its lists,
    its certificates and each DNAT rule name -- one implementation behind six names. The regex is
    borrowed from the resource-group naming rule, which the provider's own source comment states.
  EOT

  validation {
    condition     = trimspace(var.name) != ""
    error_message = "name must not be empty or whitespace."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9-]{1,128}$", var.name))
    error_message = "name must be 1 to 128 characters of alphanumerics and dashes only. The provider applies this family's shared Palo Alto name validator here; this restates its shape so a rejection is legible at plan time rather than after a create that can run for hours."
  }

  validation {
    condition     = !startswith(var.name, "-") && !endswith(var.name, "-")
    error_message = "name must not start or end with a dash. The provider checks this SEPARATELY from its character regex, which does permit a leading or trailing dash -- so restating only the regex would let a name through that the provider then rejects."
  }
}

variable "resource_group_name" {
  type        = string
  description = <<-EOT
    The resource group to create the firewall in. REQUIRED and FORCE-NEW.

    Force-new because the provider uses its `commonschema.ResourceGroupName()` helper, which supplies
    Required, ForceNew and a validator together -- a schema dump shows none of that, so it is easy to
    miss when counting immutable arguments.

    NOTE THERE IS NO `location` ARGUMENT. The firewall is created in the REGION OF ITS RULESTACK: the
    provider reads the rulestack, normalizes its location, and uses that. So the rulestack's location --
    itself force-new -- decides where this firewall lives, and a resource group in a different region
    does not move it.

    THIS RESOURCE GROUP NEED NOT BE THE HUB'S. The virtual hub and the network virtual appliance live
    wherever they live; this argument places only the firewall record. `firewall_is_in_the_virtual_hubs_resource_group`
    reports whether they coincide.
  EOT

  validation {
    condition     = trimspace(var.resource_group_name) != ""
    error_message = "resource_group_name must not be empty or whitespace."
  }
}

variable "rulestack_id" {
  type        = string
  description = <<-EOT
    The Resource ID of the local rulestack whose policy this firewall enforces. REQUIRED.

    THIS IS THE PAYOFF ARGUMENT OF THE WHOLE FAMILY. Everything the rulestack modules build -- the
    threat-prevention engines, the rules, the prefix and FQDN lists, the outbound certificates -- inspects
    no traffic at all until a firewall references the rulestack.

    NOT FORCE-NEW. A firewall can be repointed at a different rulestack in place, which swaps its entire
    policy without rebuilding it. Both the create and the update take a LOCK on the rulestack, so a
    firewall contends with every other write to that rulestack. Neither commits it.

    IT ALSO DETERMINES THE REGION. The provider reads this rulestack and creates the firewall in its
    location; there is no `location` argument.

    Example: module.rulestack.id
  EOT

  validation {
    condition     = trimspace(var.rulestack_id) != ""
    error_message = "rulestack_id must not be empty or whitespace."
  }

  validation {
    condition = can(regex(
      "^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/PaloAltoNetworks[.]Cloudngfw/localRulestacks/[^/]+$",
      trimspace(var.rulestack_id)
    ))
    error_message = <<-EOT
      rulestack_id must be a local rulestack Resource ID, anchored so it ends at the rulestack name:
      /subscriptions/<sub>/resourceGroups/<rg>/providers/PaloAltoNetworks.Cloudngfw/localRulestacks/<name>

      A child ID extends this same path, so an unanchored check would accept a rule, prefix list, FQDN
      list or certificate ID passed here by mistake. Pass the rulestack module's `id` output.
    EOT
  }
}

variable "network_profile" {
  type = object({
    virtual_hub_id               = string
    network_virtual_appliance_id = string
    public_ip_address_ids        = list(string)
    egress_nat_ip_address_ids    = optional(list(string))
    trusted_address_ranges       = optional(list(string))
  })
  description = <<-EOT
    How the firewall attaches to the Virtual WAN hub. REQUIRED -- the provider marks this block
    MinItems 1, so there is no firewall without it.

      virtual_hub_id               REQUIRED and FORCE-NEW. The Virtual WAN hub the firewall serves.
      network_virtual_appliance_id REQUIRED and FORCE-NEW. The appliance slot registered against that hub.
      public_ip_address_ids        REQUIRED. The addresses the firewall presents. Each must be a Public IP
                                   Resource ID.
      egress_nat_ip_address_ids    Optional. Addresses used for outbound SNAT. Each must be a Public IP
                                   Resource ID.
      trusted_address_ranges       Optional. Ranges the firewall treats as trusted. Each entry may be a
                                   CIDR block OR a bare IPv4 address -- the provider accepts either, which
                                   is unusual and is why this module does not force one form.

    THE APPLIANCE IS A HARD PREREQUISITE, AND IT IS A SEPARATE RESOURCE. `network_virtual_appliance_id`
    is required, so a Virtual WAN firewall cannot be created without first registering an appliance slot
    against the hub. That is the `azurerm_palo_alto_virtual_network_appliance` resource -- despite its
    name it is a Virtual WAN resource, and it is a `Microsoft.Network/networkVirtualAppliances` record
    rather than a Cloud NGFW one, so creating it needs a different permission set than creating this
    firewall. The Virtual Network deployment model has no such prerequisite.

    YOU DO NOT CHOOSE THE SUBNETS HERE, UNLIKE THE VIRTUAL NETWORK VARIANT. `trusted_subnet_id`,
    `untrusted_subnet_id` and `ip_of_trust_for_user_defined_routes` are all COMPUTED on this resource:
    Azure assigns them inside the hub and the provider reads them back. They are emitted as outputs
    instead. The Virtual Network variant takes the two subnets as optional inputs, so a configuration
    ported from it will have nowhere to put them.

    BOTH REFERENCES ARE FORCE-NEW, so a firewall cannot be moved to another hub or re-pointed at another
    appliance in place -- either change destroys and recreates it, which takes hours.

    THE PUBLIC IP ADDRESSES MUST ALREADY EXIST and be in the same region as the rulestack. Nothing here
    verifies that.
  EOT

  validation {
    condition = can(regex(
      "^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Network/virtualHubs/[^/]+$",
      trimspace(var.network_profile.virtual_hub_id)
    ))
    error_message = "network_profile.virtual_hub_id must be a Virtual Hub Resource ID ending at /virtualHubs/<name>. Note it is a Microsoft.Network resource, not a Network.VirtualWans one, and that child IDs extend this same path -- so the check is anchored."
  }

  validation {
    condition = can(regex(
      "^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Network/networkVirtualAppliances/[^/]+$",
      trimspace(var.network_profile.network_virtual_appliance_id)
    ))
    error_message = "network_profile.network_virtual_appliance_id must be a Network Virtual Appliance Resource ID ending at /networkVirtualAppliances/<name>. Pass the appliance module's `id` output. Passing the HUB's ID here is the likely error, and the two paths are different enough that this check catches it."
  }

  validation {
    condition     = length(var.network_profile.public_ip_address_ids) > 0
    error_message = "network_profile.public_ip_address_ids must contain at least one Public IP Resource ID. A firewall with no public address cannot receive or send traffic."
  }

  validation {
    condition = alltrue([
      for i in var.network_profile.public_ip_address_ids :
      can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Network/publicIPAddresses/[^/]+$", trimspace(i)))
    ])
    error_message = "Every network_profile.public_ip_address_ids entry must be a Public IP Resource ID ending at /publicIPAddresses/<name>. Pass a public-ip module's `id` output, not its name or its address."
  }

  validation {
    condition = alltrue([
      for i in coalesce(var.network_profile.egress_nat_ip_address_ids, []) :
      can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Network/publicIPAddresses/[^/]+$", trimspace(i)))
    ])
    error_message = "Every network_profile.egress_nat_ip_address_ids entry must be a Public IP Resource ID ending at /publicIPAddresses/<name>."
  }

  validation {
    condition = alltrue([
      for r in coalesce(var.network_profile.trusted_address_ranges, []) :
      can(cidrhost(trimspace(r), 0)) || can(regex("^[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+$", trimspace(r)))
    ])
    error_message = <<-EOT
      Every network_profile.trusted_address_ranges entry must be a CIDR block or a bare IPv4 address.

      The provider accepts BOTH forms here -- its validator is an either-or of IsCIDR and IsIPv4Address --
      which is unusual enough to be worth knowing, since the sibling prefix list resource rejects a bare
      address outright. This check mirrors the provider rather than narrowing it.
    EOT
  }
}

variable "dns_settings" {
  type = object({
    use_azure_dns = optional(bool)
    dns_servers   = optional(list(string))
  })
  default     = null
  description = <<-EOT
    How the firewall resolves names. Optional; omit it entirely to leave the platform default.

      use_azure_dns  Use the Azure-provided resolver.
      dns_servers    AT MOST TWO IPv4 addresses to use instead.

    THE PROVIDER ENFORCES THAT THESE TWO CONFLICT, so this module does not restate the rule -- supplying
    both is rejected at plan time with a message naming them. Both fields are left unset by default for
    exactly that reason: a module default on either would satisfy the provider's ConflictsWith on every
    call and quietly disable it.

    THE TWO-SERVER CEILING IS EASY TO MISS. The provider sets MaxItems 2 on `dns_servers`, which no schema
    summary makes obvious, and a third server is rejected. Each entry must be an IPv4 address -- not a
    CIDR block, not an IPv6 address, and not a hostname.

    DNS RESOLUTION MATTERS MORE HERE THAN IT LOOKS. An FQDN list on the rulestack matches names the
    firewall can resolve, so a rulestack full of domain rules and a firewall that cannot resolve them is
    a silent mismatch that no plan will show.

    WHEN AZURE DNS IS USED, the resolver addresses Azure actually assigned are readable through the
    `azure_dns_servers` output. They are computed, so they are not visible until after an apply.
  EOT

  validation {
    condition = var.dns_settings == null ? true : alltrue([
      for s in coalesce(var.dns_settings.dns_servers, []) :
      can(regex("^[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+$", trimspace(s)))
    ])
    error_message = "Every dns_settings.dns_servers entry must be a bare IPv4 address. The provider validates each with an IPv4 check, so a CIDR block, an IPv6 address or a hostname is rejected."
  }

  validation {
    condition     = var.dns_settings == null ? true : length(coalesce(var.dns_settings.dns_servers, [])) <= 2
    error_message = "dns_settings.dns_servers accepts at most TWO entries -- the provider sets MaxItems 2. A third is rejected at plan time, and the limit is not apparent from the argument's type."
  }
}

variable "destination_nat" {
  type = map(object({
    protocol = string
    frontend_config = optional(object({
      public_ip_address_id = string
      port                 = number
    }))
    backend_config = optional(object({
      public_ip_address = string
      port              = number
    }))
  }))
  default     = {}
  description = <<-EOT
    Inbound DNAT rules, keyed by name. Optional.

    KEYED BY NAME RATHER THAN A LIST, following this suite's convention: the provider models this as a
    list whose entries each carry a `name`, and a map keyed on that name means adding or removing one
    rule never re-indexes the others.

      <key>            The rule's name, supplied as the map key.
      protocol         REQUIRED. `TCP` or `UDP`.
      frontend_config  What the outside world connects to: a Public IP Resource ID and a port.
      backend_config   Where the traffic is sent: a private IPv4 ADDRESS (not an ID) and a port.

    NOTE THE ASYMMETRY BETWEEN THE TWO ENDPOINTS. The frontend takes a Public IP RESOURCE ID; the backend
    takes a bare IPv4 ADDRESS. They are not interchangeable and the provider validates them differently.

    THE KEY IS VALIDATED BY THE SAME NAME RULE AS THE FIREWALL ITSELF, dashes-and-alphanumerics with no
    leading or trailing dash -- the provider reuses one implementation for every name in this family.

    DNAT IS AN INBOUND EXPOSURE. Every rule here publishes an internal service on a public address, and
    the rulestack's rules decide whether that traffic is then permitted -- so a DNAT rule without a
    matching rule is a door with no policy behind it, and a DNAT rule with a permissive rule is the
    firewall's widest exposure.
  EOT

  validation {
    condition     = alltrue([for k in keys(var.destination_nat) : can(regex("^[a-zA-Z0-9-]{1,128}$", k))])
    error_message = "Every destination_nat key is used as the rule's name, so it must be 1 to 128 characters of alphanumerics and dashes only."
  }

  validation {
    condition     = alltrue([for k in keys(var.destination_nat) : !startswith(k, "-") && !endswith(k, "-")])
    error_message = "No destination_nat key may start or end with a dash. The provider validates each rule name with the same function it uses for the firewall's own name, and that function checks the dash rule separately from its character regex."
  }

  validation {
    condition     = alltrue([for v in values(var.destination_nat) : contains(["TCP", "UDP"], v.protocol)])
    error_message = "Each destination_nat protocol must be exactly \"TCP\" or \"UDP\", uppercase. Those are the only two values the provider's own enum accepts."
  }

  validation {
    condition = alltrue([
      for v in values(var.destination_nat) :
      v.frontend_config == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Network/publicIPAddresses/[^/]+$", trimspace(v.frontend_config.public_ip_address_id)))
    ])
    error_message = "Each destination_nat frontend_config.public_ip_address_id must be a Public IP Resource ID. The FRONTEND takes an ID; the backend takes a bare address."
  }

  validation {
    condition = alltrue([
      for v in values(var.destination_nat) :
      v.backend_config == null ? true : can(regex("^[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+$", trimspace(v.backend_config.public_ip_address)))
    ])
    error_message = "Each destination_nat backend_config.public_ip_address must be a bare IPv4 address, not a Resource ID. The BACKEND takes an address; the frontend takes an ID. The provider's field name is confusingly `public_ip_address` even though this is normally a private address."
  }

  validation {
    condition = alltrue(flatten([
      for v in values(var.destination_nat) : [
        v.frontend_config == null ? true : (v.frontend_config.port >= 1 && v.frontend_config.port <= 65535),
        v.backend_config == null ? true : (v.backend_config.port >= 1 && v.backend_config.port <= 65535),
      ]
    ]))
    error_message = "Every destination_nat port must be between 1 and 65535."
  }
}

variable "marketplace_offer_id" {
  type        = string
  default     = null
  description = <<-EOT
    The Azure Marketplace offer backing the firewall. Optional and FORCE-NEW.

    Left unset by default so the provider's own default applies -- currently `pan_swfw_cloud_ngfw`. There
    is no reason to change it unless Palo Alto publishes a different offer, and changing it rebuilds the
    firewall, which takes hours.
  EOT

  validation {
    condition     = var.marketplace_offer_id == null ? true : trimspace(var.marketplace_offer_id) != ""
    error_message = "marketplace_offer_id must not be empty or whitespace. Omit it entirely to take the provider's default."
  }
}

variable "plan_id" {
  type        = string
  default     = null
  description = <<-EOT
    The billing plan ID published by Liftr.PAN. Optional, and NOT force-new -- it can be changed in place.

    READ THIS BEFORE LEAVING IT UNSET. The provider's default for this argument is version-dependent, and
    the value it uses under the pinned provider line is one the vendor has withdrawn:

      - Pinned line default:  `panw-cloud-ngfw-payg`  -- which the provider's own documentation describes
                              as "defined as stop sell", kept as the default only "to not break any
                              existing resources".
      - Next major line:      `panw-cngfw-payg`.

    So an empty call takes a plan that is no longer sold, and a later provider upgrade will propose
    changing it -- an in-place update, since this argument is not force-new.

    THIS MODULE DOES NOT PICK A PLAN FOR YOU. Choosing a billing plan is a purchasing decision, and this
    suite's secure-by-default rule covers exposure rather than spend -- the same boundary that keeps the
    rulestack's paid threat-prevention engines undefaulted. What the module does instead is report the
    situation through `takes_the_providers_default_billing_plan` and
    `the_default_billing_plan_is_stop_sell_under_this_provider_line`, so the choice is visible rather
    than inherited by accident.

    Set it explicitly for a new deployment, after checking which plan is currently offered.
  EOT

  validation {
    condition     = var.plan_id == null ? true : (trimspace(var.plan_id) != "" && length(var.plan_id) <= 50)
    error_message = "plan_id must be 1 to 50 characters and not whitespace. Omit it entirely to take the provider's default -- but read the note about that default first."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = <<-EOT
    Tags to apply to the firewall.

    Worth noting because it is rare in this family: of the ten palo modules in this library, only the two
    firewalls and the rulestack's rule expose tags at all. The rulestack itself does not, nor do its
    lists, its certificates or the appliance.
  EOT
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default     = {}
  description = <<-EOT
    Per-operation timeouts. All four are honored, each declared on its own CRUD function.

    THE DEFAULTS HERE ARE AN ORDER OF MAGNITUDE LONGER THAN ANYTHING ELSE IN THIS FAMILY: create 3 HOURS,
    update 3 HOURS, delete 2 HOURS, read 5 minutes -- verified per CRUD function, and identical to the
    Virtual Network variant's. Deploying a Cloud NGFW appliance is genuinely slow, and those numbers are
    the provider's own estimate of how slow. Plan CI timeouts accordingly, and do not shorten these
    without a reason.

    Terraform SILENTLY DISCARDS keys this object does not declare, so a misspelled key is dropped without
    an error. There are exactly four.
  EOT

  validation {
    condition = alltrue([
      for v in values(var.timeouts) :
      v == null ? true : can(regex("^(0|([0-9]+([.][0-9]+)?(ns|us|ms|s|m|h))+)$", v))
    ])
    error_message = "Each timeout must be a Go duration string such as \"3h\", \"180m\" or \"90s\"."
  }
}
