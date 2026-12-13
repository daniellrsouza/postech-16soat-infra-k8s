# Fase 4 — NoSQL do execution-service (D4). On-demand (PAY_PER_REQUEST): sem
# capacidade provisionada parada cobrando; no volume do trabalho fica no free tier.

resource "aws_dynamodb_table" "execution_ordens" {
  name         = "${var.environment}-execution-ordens"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "osId"

  attribute {
    name = "osId"
    type = "N"
  }

  tags = local.tags
}

resource "aws_dynamodb_table" "execution_catalogo" {
  name         = "${var.environment}-execution-catalogo"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "tipo"
  range_key    = "id"

  attribute {
    name = "tipo"
    type = "S"
  }

  attribute {
    name = "id"
    type = "S"
  }

  tags = local.tags
}

# Idempotência dos consumidores: messageId já processado, expira em 7 dias.
resource "aws_dynamodb_table" "execution_mensagens" {
  name         = "${var.environment}-execution-mensagens"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "messageId"

  attribute {
    name = "messageId"
    type = "S"
  }

  ttl {
    attribute_name = "expiraEm"
    enabled        = true
  }

  tags = local.tags
}
