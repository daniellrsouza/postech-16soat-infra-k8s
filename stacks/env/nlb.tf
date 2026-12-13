# P7 / Fase 4: um listener + target group por serviço e ambiente no NLB interno
# compartilhado, apontando para o NodePort fixo do Service de cada microsserviço.
resource "aws_lb_target_group" "app" {
  for_each = local.node_ports

  name        = local.target_group_names[each.key]
  port        = each.value
  protocol    = "TCP"
  target_type = "instance"
  vpc_id      = local.shared["vpc-id"]

  health_check {
    protocol            = "HTTP"
    path                = var.app_health_path
    matcher             = "200"
    interval            = 15
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = merge(local.tags, { Service = each.key })
}

resource "aws_lb_listener" "app" {
  for_each = local.node_ports

  load_balancer_arn = local.shared["nlb-arn"]
  port              = each.value
  protocol          = "TCP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app[each.key].arn
  }
}

# Registra os nós do node group (via Auto Scaling Group) em cada target group.
resource "aws_autoscaling_attachment" "app" {
  for_each = local.node_ports

  autoscaling_group_name = local.shared["eks-node-asg-name"]
  lb_target_group_arn    = aws_lb_target_group.app[each.key].arn
}

# Os nós usam o security group do cluster; libera só os NodePorts deste
# ambiente para dentro da VPC (NLB e VPC Link).
resource "aws_vpc_security_group_ingress_rule" "node_port" {
  for_each = local.node_ports

  security_group_id = local.shared["eks-cluster-sg-id"]
  description       = "NodePort do ${each.key} (${var.environment}) a partir da VPC"
  cidr_ipv4         = local.shared["vpc-cidr"]
  ip_protocol       = "tcp"
  from_port         = each.value
  to_port           = each.value
}

# Recursos da Fase 3 (um só serviço) viram a instância do os-service.
moved {
  from = aws_lb_target_group.app
  to   = aws_lb_target_group.app["os-service"]
}

moved {
  from = aws_lb_listener.app
  to   = aws_lb_listener.app["os-service"]
}

moved {
  from = aws_autoscaling_attachment.app
  to   = aws_autoscaling_attachment.app["os-service"]
}

moved {
  from = aws_vpc_security_group_ingress_rule.node_port
  to   = aws_vpc_security_group_ingress_rule.node_port["os-service"]
}
