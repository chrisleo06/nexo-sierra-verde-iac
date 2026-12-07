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
  description = "IP pública o CIDR del laboratorio para restringir SSH y WireGuard (ej. 200.x.x.x/32)"
  type        = string
  default     = "0.0.0.0/0"
}
