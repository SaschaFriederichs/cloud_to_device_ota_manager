variable "region" {
  description = "AWS region."
  type        = string
  default     = "eu-central-1"

}

variable "cidr_blocks" {
  description = "CIDR blocks for the subnets."
  type        = list(string)
  default = [
    "10.0.0.0/16",
    "10.0.1.0/24",
    "10.0.2.0/24",
    "10.0.3.0/24",
    "10.0.4.0/24"
  ]
}

variable "availability_zones" {
  description = "Availability zones for subnets."
  type        = list(string)
  default = [
    "eu-central-1a",
    "eu-central-1b"
  ]

}