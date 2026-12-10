variable "location" {
  description = "Región de Azure permitida por Azure for Students (menor latencia desde México)"
  type        = string
  default     = "northcentralus"
}

variable "vm_size" {
  description = "Tamaño económico compatible con Azure for Students (x86_64)"
  type        = string
  default     = "Standard_B2als_v2"
}

variable "ssh_public_key_path" {
  description = "Ruta a la llave pública SSH local (fuera del repositorio)"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "allowed_ssh_cidr" {
  description = "IP pública o CIDR del laboratorio para restringir SSH y WireGuard (ej. 189.203.10.25/32)"
  type        = string

  validation {
    condition     = var.allowed_ssh_cidr != "0.0.0.0/0"
    error_message = "Por seguridad no se permite 0.0.0.0/0. Define la IP pública de tu laboratorio en terraform.tfvars (ej. 189.x.x.x/32)."
  }
}
