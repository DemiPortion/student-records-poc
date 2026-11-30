variable "region" {
  type    = string
  default = "us-east-1"
}

variable "ami_id" {
  type        = string
  description = "Ubuntu Server 26.04 LTS"
  default     = "ami-02fffd5f990bcc920"
}

variable "image" {
  type    = string
  default = "ghcr.io/demiportion/student-records:latest"
}

variable "my_ip_cidr" {
  type        = string
  description = "Ton IP publique en /32"
}

variable "db_password" {
  type      = string
  sensitive = true
}
