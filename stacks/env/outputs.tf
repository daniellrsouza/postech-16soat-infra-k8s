output "environment" {
  value = var.environment
}

output "api_endpoint" {
  description = "URL pública da API do ambiente"
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "app_node_port" {
  value = local.node_port
}

output "k8s_namespace" {
  value = kubernetes_namespace_v1.this.metadata[0].name
}

output "saga_queues" {
  description = "Filas da saga (Fase 4)"
  value       = { for k, q in aws_sqs_queue.saga : k => q.url }
}

output "saga_topics" {
  description = "Tópicos SNS da saga (Fase 4)"
  value       = { for k, t in aws_sns_topic.saga : k => t.arn }
}

output "dynamodb_tables" {
  description = "Tabelas DynamoDB do execution-service (Fase 4)"
  value = [
    aws_dynamodb_table.execution_ordens.name,
    aws_dynamodb_table.execution_catalogo.name,
    aws_dynamodb_table.execution_mensagens.name,
  ]
}
