output "acs_id" {
    description = "The ID of the Communication Service"
    value       = azurerm_communication_service.main.*.id[0]
  
}

output "acs_name" {
    description = "The name of the Communication Service"
    value       = azurerm_communication_service.main.*.name[0]
  
}

output "acs_primary_connection_string" {
    description = "The primary connection string of the Communication Service"
    value       = try(azurerm_communication_service.main.*.primary_connection_string[0], null)
  
}

output "acs_secondary_connection_string" {
    description = "The secondary connection string of the Communication Service"
    value       = try(azurerm_communication_service.main.*.secondary_connection_string[0], null)
  
}

output "acs_primary_key" {
    description = "The primary key of the Communication Service"
    value       = try(azurerm_communication_service.main.*.primary_key[0], null)
  
}

output "acs_secondary_key" {
    description = "The secondary key of the Communication Service"
    value       = try(azurerm_communication_service.main.*.secondary_key[0], null)
  
}

output "acs_hostname" {
    description = "The hostname of the Communication Service"
    value       = try(azurerm_communication_service.main.*.hostname[0], null)
  
}

output "dns_records_to_create" {
    description = "The DNS records to create for domain verification"
    value       = {
        for domain, vr in local.vr_by_domain :
        domain => {
            domain_txt = try({
                name = vr.Domain.var.name
                type = vr.Domain.type
                ttl = try(vr.Domain.ttl, 3000)
                value = vr.Domain.value
            }, null)
            spf_txt = try({
                name = vr.SPF.var.name
                type = vr.SPF.type
                ttl = try(vr.SPF.ttl, 3000)
                value = vr.SPF.value
            }, null)
            dkim1_cname = try({
                name = vr.DKIM1.var.name
                type = vr.DKIM1.type
                ttl = try(vr.DKIM1.ttl, 3000)
                value = vr.DKIM1.value
            }, null)
            dkim2_cname = try({
                name = vr.DKIM2.var.name
                type = vr.DKIM2.type
                ttl = try(vr.DKIM2.ttl, 3000)
                value = vr.DKIM2.value
            }, null)
        }
    }
  
}

output "verification_states" {
    description = "The verification states of the domains"
    value       = local.vs_by_domain
    }

output "sender_addresses" {
    description = "The sender addresses for the domains"
    value       = {
        for d, dom in azurerm_email_communication_service_domain.main :
        d => [
            for s in values(azurerm_email_communication_service_domain_sender_username.main) :
            "${s.name}@${d}"
            if s.email_service_domain_id == dom.id
        ]
    }
  
}
  