terraform {
  backend "s3" {
    # Pass bucket via: terraform init -backend-config="bucket=my-bookmark-tfstate-<account_id>"
    key          = "prod/terraform.tfstate"
    region       = "ap-northeast-1"
    encrypt      = true
    use_lockfile = true
  }
}
