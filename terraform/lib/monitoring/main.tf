
resource "aws_sns_topic" "incidents" {
  name = "shopops-incidents-alerts"

  tags = {
    Project = "ShopOps"
  }
}

resource "aws_lambda_function" "incident_handler" {
  function_name = "shopops-incident-handler"
  description   = "Stores CloudWatch incidents in DynamoDB and S3"

  role    = var.lambda_role_arn
  runtime = "python3.12"
  handler = "lambda_function.lambda_handler"

  filename         = "${path.module}/lambda_function.zip"
  source_code_hash = filebase64sha256("${path.module}/lambda_function.zip")

  timeout     = 30
  memory_size = 128

  environment {
    variables = {
      INCIDENTS_TABLE = var.incidents_table_name
      REPORTS_BUCKET  = var.reports_bucket_name
    }
  }

  tags = {
    Project = "ShopOps"
  }
}

resource "aws_lambda_permission" "allow_sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.incident_handler.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.incidents.arn
}

resource "aws_sns_topic_subscription" "lambda" {
  topic_arn = aws_sns_topic.incidents.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.incident_handler.arn

  depends_on = [
    aws_lambda_permission.allow_sns
  ]
}

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/shopops-incident-handler"
  retention_in_days = 7

  tags = {
    Project = "ShopOps"
  }
}

resource "aws_cloudwatch_metric_alarm" "eks_node_cpu" {
  alarm_name          = "shopops-eks-node-cpu-high"
  alarm_description   = "EKS worker node CPU utilization exceeds 75%"
  comparison_operator = "GreaterThanThreshold"

  evaluation_periods = 2
  metric_name        = "CPUUtilization"
  namespace          = "AWS/EC2"
  period             = 300
  statistic          = "Average"
  threshold          = 75

  dimensions = {
    AutoScalingGroupName = var.eks_node_autoscaling_group_names[0]
  }

  alarm_actions      = [aws_sns_topic.incidents.arn]
  treat_missing_data = "notBreaching"

  tags = {
    Project = "ShopOps"
  }
}
