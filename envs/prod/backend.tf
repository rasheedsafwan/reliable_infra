terraform {
    backend "s3" {
        bucket        = "reliable-infra-tf-state-bucket"
        key           = "prod/terraform.tfstate"
        region        = "us-east-1" 
        dynamodb_table = "reliable-infra-tf-lock"
        encrypt        = true
    }
}