variable "shared" {
    type = any
  
}

variable "acs_name" {
    type = string
    description = "The name of the communication service resource. Changing this forces a new resource to be created"
}

variable "acs_enable_email_service" {
    type = bool
    description = "Enable Email Communication Service"
    default = true
  
}

variable "acs_email_name" {
    type = string
    description = "The name of the email communication service resource. Changing this forces a new resource to be created"
  
}

variable "acs_email_domain_user_engagement_tracking_enabled" {
    type = bool
    description = "Enable user engagement tracking for the email communication service domain."
    default = false
  
}

variable "acs_data_location" {
    type = string
    description = "The data location of the communication service resource."
    default = "UK"
  
}

variable "log_analytics_id" {
    type = string
    description = "The Log Analytics Workspace ID for diagnostics."
  
}

variable "tags" {
    type = map(string)
    description = "A map of tags to assign to the resource."
    default = {}
  
}


variable "azapi_version" {
    type = string
    description = "The API version to use for azapi resources."
    default = "2025-01-25-preview"
  
}

variable "acs_domains" {
    type = list(object({
        name                = string
        management          = string
        dns_records_created = bool
        link_to_acs_now     = bool
        senders = list(object({
            username     = string
            display_name = string
        }))
    }))
    description = "List of domains for the email communication service."
    default = []
  
}

variable "disable_local_auth" {
    type = bool
    description = "Disable local authentication for the communication service."
  
}

variable "identity_ids" {
    type = list(string)
    description = "List of user assigned identity IDs to associate with the communication service."
    default = null
  
}