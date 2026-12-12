resource "aws_ecr_repository" "services" {
  for_each = toset([
    "catalog",
    "cart",
    "checkout",
    "orders",
    "ui"
  ])

  name                 = "retail-${each.key}"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Project = "ShopOps"
  }
}