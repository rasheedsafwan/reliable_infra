resource "aws_route53_zone" "private" {
  name = "reliable-infra.internal"

  vpc {
    vpc_id = var.vpc_id
  }

  comment = "Private zone for internal testing — no real domain needed"
}

resource "aws_s3_bucket" "failover_page" {
  bucket = "reliable-infra-failover-page-${var.unique_suffix}"
}

resource "aws_s3_bucket_website_configuration" "failover_page" {
  bucket = aws_s3_bucket.failover_page.id
  index_document { suffix = "index.html" }
}

resource "aws_s3_object" "failover_index" {
  bucket       = aws_s3_bucket.failover_page.id
  key          = "index.html"
  content      = "<h1>This app is temporarily unavailable</h1>"
  content_type = "text/html"
}

resource "aws_route53_health_check" "alb" {
  fqdn              = var.alb_dns_name
  port              = 80
  type              = "HTTP"
  resource_path     = "/health"
  failure_threshold = 3
  request_interval  = 30
}

resource "aws_route53_record" "primary" {
  zone_id        = aws_route53_zone.private.zone_id
  name           = "app.reliable-infra.internal"
  type           = "A"
  set_identifier = "primary"

  failover_routing_policy { type = "PRIMARY" }
  health_check_id = aws_route53_health_check.alb.id

  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "secondary" {
  zone_id        = aws_route53_zone.private.zone_id
  name           = "app.reliable-infra.internal"
  type           = "A"
  set_identifier = "secondary"

  failover_routing_policy { type = "SECONDARY" }

  alias {
    name                   = aws_s3_bucket_website_configuration.failover_page.website_domain
    zone_id                = aws_s3_bucket.failover_page.hosted_zone_id
    evaluate_target_health = false
  }
}