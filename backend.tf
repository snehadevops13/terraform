# ---------------------- Task - 1 ---------------------- SubTask - 1 ----------------------
terraform {
   backend "s3" {
    bucket = "my-tf-state-bucket-2026" 
    key    = "terraform.tfstate"
    region = "us-east-1"
  }
}