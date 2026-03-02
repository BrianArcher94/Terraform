#----------------------------------------------------------
# Local Declaration
#----------------------------------------------------------
locals {
    domains_by_name = {for d in var.acs_domains : d.name => d}

    vr_by_domain = {
        for k, res in data.azapi_resource.domain_details : k => try(res.output.properties.verificationRecords, {})
    }
    vs_by_domain = {
        for k, res in data.azapi_resource.domain_details : k => try(res.output.properties.validationStates, {})
    }

    sender_flat = flatten([
        for d in var.acs_domains : [
            for s in coalesce(d.semnders, []) : {
                key        = "${d.name}-${s.username}"
                domain_name = d.name
                username   = s.username
                display_name = coalesce(s.display_name, "NO Reply")
            }
        ]
    ])

    sender_map = {for t in local.sender_flat : t.key => t}

    identity_ids_list = var.identity_ids != null ? var.identity_ids : []

    user_assigned_identity_map = {
        for id in local.identity_ids_list : id => {}
    }

}

#----------------------------------------------------------
# Scaffolding Creation
#----------------------------------------------------------

resource "azurerm_communication_service" "main" {
    name               = var.acs_name
    resource_group_name = var.shared.resg.name
    data_location = var.acs_data_location
    tags = var.tags
  
}

resource "azurerm_email_communication_service" "main" {
    count = var.acs_enable_email_service == true ? 1 : 0
    name = var.acs_email_name
    resource_group_name = var.shared.resg.name
    data_location = var.acs_data_location
    tags = var.tags
  
}

resource "azurerm_email_communication_service_domain" "main" {
  for_each = local.domains_by_name

  name = each.value.name
  email_service_id = azurerm_email_communication_service.main[0].id
  domain_management = each.value.management
  user_engagement_tracking_enabled = var.acs_email_domain_user_engagement_tracking_enabled

  tags = merge(var.tags, {
    DomainName = try(each.value.name, "")
  })

}

// Domain verification
resource "azapi_resource_action" "validate_domain" {
    for_each = {
        for d in var.acs_domains : d.name => d if coalesce(d.dns_records_created, false)
    }

    type = "Microsoft.Communication/EmailCommunicationServices/domains@${var.azapi_version}"
    action = "initiateVerification"
    resource_id = azurerm_email_communication_service_domain.main[each.key].id

    body = {
        verificationType = "Domain"
    }
  
}

// SPF record validation
resource "azapi_resource_action" "validate_spf" {
    for_each = {
        for d in var.acs_domains : d.name => d if coalesce(d.dns_records_created, false)
    }

    type = "Microsoft.Communication/EmailCommunicationServices/domains@${var.azapi_version}"
    action = "initiateVerification"
    resource_id = azurerm_email_communication_service_domain.main[each.key].id

    body = {
        verificationType = "spf"
    }
    
    depends_on = [ azapi_resource_action.validate_domain ]
}

// DKIM record validation
resource "azapi_resource_action" "validate_dkim" {
    for_each = {
        for d in var.acs_domains : d.name => d if coalesce(d.dns_records_created, false)
    }

    type = "Microsoft.Communication/EmailCommunicationServices/domains@${var.azapi_version}"
    action = "initiateVerification"
    resource_id = azurerm_email_communication_service_domain.main[each.key].id

    body = {
        verificationType = "DKIM"
    }
    
    depends_on = [ azapi_resource_action.validate_spf ]
}

// DKIM record validation
resource "azapi_resource_action" "validate_dkim2" {
    for_each = {
        for d in var.acs_domains : d.name => d if coalesce(d.dns_records_created, false)
    }

    type = "Microsoft.Communication/EmailCommunicationServices/domains@${var.azapi_version}"
    action = "initiateVerification"
    resource_id = azurerm_email_communication_service_domain.main[each.key].id

    body = {
        verificationType = "DKIM2"
    }
    
    depends_on = [ azapi_resource_action.validate_dkim ]
}

resource "azurerm_communication_service_email_domain_association" "main" {
    for_each = {
        for d in var.acs_domains : d.name => d if coalesce(d.link_to_acs_now, false)
    }
    communication_service_id = azurerm_communication_service.main.id
    email_service_domain_id = azurerm_email_communication_service_domain.main[each.key].id
  
}

resource "azurerm_email_communication_service_domain_sender_username" "main" {
    for_each = local.sender_map

    name = each.value.username
    email_service_domain_id = azurerm_email_communication_service_domain.main[each.value.domain_name].id
    display_name = each.value.display_name
  
}

// Pull required DNS records and verification states
data "azapi_resource" "domain_details" {
    for_each =  azurerm_email_communication_service_domain.main

    type = "Microsoft.Communication/EmailCommunicationServices/domains@${var.azapi_version}"
    name = each.value.name
    parent_id = azurerm_email_communication_service.main[0].id

    response_export_values = [
        "properties.verificationRecords", 
        "properties.validationStates"
        ]

    depends_on = [azurerm_email_communication_service_domain.main]
}

// Update ACS local auth and identity settings
resource "azapi_update_resource" "main" {
    type = "Microsoft.Communication/CommunicationServices@2025-05-01"
    resource_id = azurerm_communication_service.main.id

    body = {
        properties = {
            disableLocalAuth = var.disable_local_auth
        },

        identity = {
            type = var.identity_ids != null ? "systemAssigned,UserAssigned" : "systemAssigned"
            userAssignedIdentities = local.user_assigned_identity_map
        }
    }
  
}

resource "azurerm_monitor_diagnostic_setting" "main-acs" {
    name = azurerm_communication_service.main.name
    target_resource_id = azurerm_communication_service.main.id
    log_analytics_workspace_id = var.log_analytics_id

    enabled_log {
      category_group = "allLogs"
    }

    enabled_log {
      category_group = "allLogs"
    }

    enabled_metric {
        category = "AllMetrics"
    }
  
}