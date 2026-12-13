locals {
  shared_prefix = "/${var.project_name}/shared"
  env_prefix    = "/${var.project_name}/${var.environment}"

  # NodePort de cada serviço neste ambiente.
  node_ports = { for svc, portas in var.node_ports : svc => portas[var.environment] }
  node_port  = local.node_ports["os-service"]

  # O os-service herda os recursos da Fase 3 (mesmo nome de target group),
  # para o Terraform não recriar o que já existe.
  target_group_names = {
    os-service        = "tg-${var.project_name}-${var.environment}"
    billing-service   = "tg-tc-billing-${var.environment}"
    execution-service = "tg-tc-execution-${var.environment}"
  }

  shared = { for k, p in data.aws_ssm_parameter.shared : k => p.value }

  tags = {
    Project     = "postech-16soat"
    Repository  = "postech-16soat-infra-k8s"
    Stack       = "env"
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
