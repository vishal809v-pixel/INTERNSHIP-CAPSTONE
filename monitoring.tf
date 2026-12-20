resource "google_monitoring_notification_channel" "email" {
  display_name = "Ops email"
  type         = "email"
  labels = {
    email_address = var.alert_email
  }
  depends_on = [google_project_service.apis]
}

# --- Uptime check on the public web tier ---
resource "google_monitoring_uptime_check_config" "web" {
  display_name = "web-healthz"
  timeout      = "10s"
  period       = "60s"

  http_check {
    path = "/healthz"
    port = 80
  }

  monitored_resource {
    type = "uptime_url"
    labels = {
      project_id = var.project_id
      host       = google_compute_address.web.address
    }
  }
}

# Alert 1: website down
resource "google_monitoring_alert_policy" "web_down" {
  display_name = "Web tier is down (uptime check failing)"
  combiner     = "OR"

  conditions {
    display_name = "Uptime check failed"
    condition_threshold {
      filter          = "metric.type=\"monitoring.googleapis.com/uptime_check/check_passed\" AND metric.label.check_id=\"${google_monitoring_uptime_check_config.web.uptime_check_id}\" AND resource.type=\"uptime_url\""
      comparison      = "COMPARISON_GT"
      threshold_value = 1
      duration        = "120s"

      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_NEXT_OLDER"
        cross_series_reducer = "REDUCE_COUNT_FALSE"
        group_by_fields      = ["resource.label.*"]
      }
    }
  }

  notification_channels = [google_monitoring_notification_channel.email.id]
  documentation {
    content   = "Follow docs/runbook.md, Failure 1."
    mime_type = "text/markdown"
  }
}

# Alert 2: database disk filling up (needs Ops Agent, installed by startup script)
resource "google_monitoring_alert_policy" "db_disk" {
  display_name = "Database disk above 80%"
  combiner     = "OR"

  conditions {
    display_name = "Disk used > 80%"
    condition_threshold {
      filter          = "resource.type=\"gce_instance\" AND resource.label.instance_id=\"${google_compute_instance.db.instance_id}\" AND metric.type=\"agent.googleapis.com/disk/percent_used\" AND metric.label.state=\"used\""
      comparison      = "COMPARISON_GT"
      threshold_value = 80
      duration        = "300s"

      aggregations {
        alignment_period   = "300s"
        per_series_aligner = "ALIGN_MEAN"
      }
    }
  }

  notification_channels = [google_monitoring_notification_channel.email.id]
  documentation {
    content   = "Follow docs/runbook.md, Failure 2."
    mime_type = "text/markdown"
  }
}

# Alert 3: sustained high CPU on either VM
resource "google_monitoring_alert_policy" "cpu_high" {
  display_name = "VM CPU above 80% for 10 minutes"
  combiner     = "OR"

  conditions {
    display_name = "CPU utilization > 80%"
    condition_threshold {
      filter          = "resource.type=\"gce_instance\" AND metric.type=\"compute.googleapis.com/instance/cpu/utilization\""
      comparison      = "COMPARISON_GT"
      threshold_value = 0.8
      duration        = "600s"

      aggregations {
        alignment_period   = "300s"
        per_series_aligner = "ALIGN_MEAN"
      }
    }
  }

  notification_channels = [google_monitoring_notification_channel.email.id]
}
