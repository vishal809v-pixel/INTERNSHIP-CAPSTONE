variable "project_id" {
  description = "Google Cloud project ID"
  type        = string
}

variable "region" {
  type    = string
  default = "asia-south1"
}

variable "zone" {
  type    = string
  default = "asia-south1-a"
}

variable "alert_email" {
  description = "Email address that receives monitoring alerts"
  type        = string
}

variable "machine_type" {
  type    = string
  default = "e2-small"
}

variable "db_disk_size_gb" {
  description = "Size of the database data disk"
  type        = number
  default     = 20
}
