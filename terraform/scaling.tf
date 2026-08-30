resource "aws_appautoscaling_target" "service" {
  for_each           = { frontend = aws_ecs_service.frontend.name, backend = aws_ecs_service.backend.name }
  max_capacity       = 4
  min_capacity       = 0
  resource_id        = "service/${aws_ecs_cluster.main.name}/${each.value}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}
resource "aws_appautoscaling_policy" "cpu" {
  for_each           = aws_appautoscaling_target.service
  name               = "${each.key}-cpu"
  policy_type        = "TargetTrackingScaling"
  resource_id        = each.value.resource_id
  scalable_dimension = each.value.scalable_dimension
  service_namespace  = each.value.service_namespace
  target_tracking_scaling_policy_configuration {
    target_value = 60
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    scale_in_cooldown  = 300
    scale_out_cooldown = 60

  }
}
data "archive_file" "watcher" {
  type        = "zip"
  source_file = "${path.module}/lambda/idle_watcher.py"
  output_path = "${path.module}/idle_watcher.zip"
}
resource "aws_iam_role" "watcher" {
  name               = "${var.project}-idle-watcher"
  assume_role_policy = jsonencode({ Version = "2012-10-17", Statement = [{ Effect = "Allow", Principal = { Service = "lambda.amazonaws.com" }, Action = "sts:AssumeRole" }] })
}
resource "aws_iam_role_policy" "watcher" {
  role = aws_iam_role.watcher.id
  policy = jsonencode({ Version = "2012-10-17", Statement = [
    { Effect = "Allow", Action = ["cloudwatch:GetMetricData"], Resource = "*" },
    { Effect = "Allow", Action = ["ecs:DescribeServices", "ecs:UpdateService"], Resource = [aws_ecs_service.frontend.id, aws_ecs_service.backend.id] },
    { Effect = "Allow", Action = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"], Resource = "arn:aws:logs:${var.region}:${data.aws_caller_identity.me.account_id}:*" }
  ] })
}
resource "aws_lambda_function" "watcher" {
  function_name    = "${var.project}-idle-watcher"
  role             = aws_iam_role.watcher.arn
  handler          = "idle_watcher.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.watcher.output_path
  source_code_hash = data.archive_file.watcher.output_base64sha256
  timeout          = 30
  environment {
    variables = { CLUSTER = aws_ecs_cluster.main.name, SERVICES = "frontend,backend", LB = aws_lb.main.arn_suffix, IDLE_MINUTES = tostring(var.idle_minutes) }
  }
}
resource "aws_cloudwatch_event_rule" "watcher" {
  name                = "${var.project}-idle-watcher"
  schedule_expression = "rate(1 minute)"
}
resource "aws_cloudwatch_event_target" "watcher" {
  rule = aws_cloudwatch_event_rule.watcher.name
  arn  = aws_lambda_function.watcher.arn
}
resource "aws_lambda_permission" "events" {
  statement_id  = "EventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.watcher.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.watcher.arn
}
resource "aws_cloudwatch_metric_alarm" "unhealthy" {
  alarm_name          = "${var.project}-backend-unhealthy"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  dimensions          = { TargetGroup = aws_lb_target_group.backend.arn_suffix, LoadBalancer = aws_lb.main.arn_suffix }
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 2
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
}

