# --- AWS Elastic Container Registry ---
resource "aws_ecr_repository" "hello_world" {
  name                 = "hello-world-app"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = local.tags
}
