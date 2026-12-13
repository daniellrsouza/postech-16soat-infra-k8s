# Fase 4 — mensageria da saga (D3: SNS + SQS), uma topologia por ambiente.
#
#   os-service  ──comandos──▶  SQS <env>-execution-commands ──▶ execution-service
#   os-service  ──comandos──▶  SQS <env>-billing-commands   ──▶ billing-service
#   execution   ──eventos───▶  SNS <env>-execution-events ─┐
#   billing     ──eventos───▶  SNS <env>-billing-events   ─┴▶ SQS <env>-os-saga-events ──▶ os-service
#
# Toda fila tem DLQ (5 tentativas). Assinaturas com raw delivery: a fila recebe o
# JSON do envelope MensagemSaga sem o invólucro do SNS. Custo: SQS/SNS cobram por
# requisição e ficam dentro do free tier no volume do trabalho.

locals {
  saga_queues = {
    "execution-commands" = "comandos do orquestrador para o execution-service"
    "billing-commands"   = "comandos do orquestrador para o billing-service"
    "os-saga-events"     = "eventos dos participantes para o orquestrador (os-service)"
  }

  saga_topics = ["execution-events", "billing-events"]
}

resource "aws_sqs_queue" "saga_dlq" {
  for_each = local.saga_queues

  name                      = "${var.environment}-${each.key}-dlq"
  message_retention_seconds = 1209600 # 14 dias para investigar a mensagem
  sqs_managed_sse_enabled   = true
  tags                      = local.tags
}

resource "aws_sqs_queue" "saga" {
  for_each = local.saga_queues

  name                       = "${var.environment}-${each.key}"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 345600 # 4 dias
  receive_wait_time_seconds  = 20     # long polling: menos requisições vazias
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.saga_dlq[each.key].arn
    maxReceiveCount     = 5
  })

  tags = merge(local.tags, { Description = each.value })
}

resource "aws_sns_topic" "saga" {
  for_each = toset(local.saga_topics)

  name = "${var.environment}-${each.key}"
  tags = local.tags
}

resource "aws_sns_topic_subscription" "os_saga_events" {
  for_each = aws_sns_topic.saga

  topic_arn            = each.value.arn
  protocol             = "sqs"
  endpoint             = aws_sqs_queue.saga["os-saga-events"].arn
  raw_message_delivery = true
}

# Os tópicos só conseguem entregar na fila com esta policy.
resource "aws_sqs_queue_policy" "os_saga_events" {
  queue_url = aws_sqs_queue.saga["os-saga-events"].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "PermitirTopicosDaSaga"
      Effect    = "Allow"
      Principal = { Service = "sns.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.saga["os-saga-events"].arn
      Condition = {
        ArnEquals = { "aws:SourceArn" = [for t in aws_sns_topic.saga : t.arn] }
      }
    }]
  })
}
