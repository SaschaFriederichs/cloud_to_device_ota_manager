# Terraform state backend S3 bucket
terraform {
  backend "s3" {
    bucket         = "cloud-to-device-ota-manager-tf-state"
    key            = "terraform.tfstate"
    region         = "eu-central-1"
    use_lockfile   = true
    encrypt        = true
  }
}
