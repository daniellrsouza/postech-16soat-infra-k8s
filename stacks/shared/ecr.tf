resource "aws_ecr_repository" "app" {
  name                 = "${var.project_name}-backend"
  image_tag_mutability = "MUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Manter somente as 10 imagens mais recentes (homolog e prod compartilham o repositório)"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 10
      }
      action = {
        type = "expire"
      }
    }]
  })
}

# Fase 4: um repositório por microsserviço. O nome é o mesmo do serviço, usado
# como ECR_REPOSITORY no pipeline de cada repo. O repositório do monolito acima
# continua até a Fase 3 ser desligada.
locals {
  microservices = ["os-service", "billing-service", "execution-service"]
}

resource "aws_ecr_repository" "service" {
  for_each = toset(local.microservices)

  name                 = each.key
  image_tag_mutability = "MUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_ecr_lifecycle_policy" "service" {
  for_each = aws_ecr_repository.service

  repository = each.value.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Manter somente as 10 imagens mais recentes (homolog e prod compartilham o repositório)"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 10
      }
      action = {
        type = "expire"
      }
    }]
  })
}
