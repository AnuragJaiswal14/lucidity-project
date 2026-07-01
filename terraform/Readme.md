### Terraform Provisioning
This terraform is to create the AWS EKS 
## Prerequisites
# Installation of the required utilities 
1. Terraform CLI
2. AWS CLI
3. Kubectl

## Generate the AWS Access Keys from the user with the right set of permissions.
## COnfigure the AWS CLI in terminal with
aws configure

## Initialize the Terraform 
terraform init

## Verify the changes 
 terraform validate 

 ## Create the required changes 
terraform apply

## Possible Improvements.
Create a remote backend in the future an store it in S3.