output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.server.id
}

output "public_ip" {
  description = "Public IPv4 address"
  value       = aws_instance.server.public_ip
}

output "urls" {
  description = "Pages to open in the browser"
  value = {
    api        = "http://${aws_instance.server.public_ip}:5080/api/tasks"
    metrics    = "http://${aws_instance.server.public_ip}:9091/metrics"
    prometheus = "http://${aws_instance.server.public_ip}:9090/targets"
    grafana    = "http://${aws_instance.server.public_ip}:3000 (admin / admin)"
    kibana     = "http://${aws_instance.server.public_ip}:5601"
  }
}

output "traffic_command" {
  description = "Generate traffic from your computer (PowerShell, from the repo root)"
  value       = ".\\scripts\\generate-traffic.ps1 -BaseUrl http://${aws_instance.server.public_ip}:5080 -Rounds 120 -DelayMs 1000"
}

output "ssh_command" {
  description = "SSH command (PowerShell)"
  value       = "ssh -i \"$env:USERPROFILE\\.ssh\\${var.key_name}.pem\" ubuntu@${aws_instance.server.public_ip}"
}

output "deploy_logs" {
  description = "Where to see deployment progress on the server (after SSH)"
  value       = "first deploy: sudo tail -f /var/log/cloud-init-output.log | updates: journalctl -u dtist-update -f"
}
