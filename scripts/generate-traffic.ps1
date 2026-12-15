# Sends a mix of requests to the API to produce Information / Warning / Error logs.
# Usage: .\scripts\generate-traffic.ps1 [-BaseUrl http://localhost:5080] [-Rounds 3] [-DelayMs 0]
# For Grafana graphs run it for a few minutes, e.g. -Rounds 120 -DelayMs 1000
param(
    [string]$BaseUrl = "http://localhost:5080",
    [int]$Rounds = 3,
    [int]$DelayMs = 0
)

function Send-Request([string]$Method, [string]$Path, $Body = $null) {
    $params = @{ Method = $Method; Uri = "$BaseUrl$Path"; UseBasicParsing = $true }
    if ($null -ne $Body) {
        $params.Body = ($Body | ConvertTo-Json)
        $params.ContentType = "application/json"
    }
    try {
        $response = Invoke-WebRequest @params
        $status = $response.StatusCode
    } catch {
        $status = $_.Exception.Response.StatusCode.value__
    }
    Write-Host ("{0,-6} {1,-20} -> {2}" -f $Method, $Path, $status)
}

for ($i = 1; $i -le $Rounds; $i++) {
    Write-Host "==> Round $i"
    Send-Request GET  "/health"
    Send-Request POST "/api/tasks" @{ title = "Prepare lab report $i" }
    Send-Request POST "/api/tasks" @{ title = "Take screenshots $i" }
    Send-Request GET  "/api/tasks"
    Send-Request GET  "/api/tasks/1"
    Send-Request POST "/api/tasks" @{ title = "" }   # 400 -> Warning
    Send-Request GET  "/api/tasks/999"               # 404 -> Warning
    Send-Request DELETE "/api/tasks/$($i * 2)"
    Send-Request GET  "/api/fail"                    # 500 -> Error
    if ($DelayMs -gt 0) { Start-Sleep -Milliseconds $DelayMs }
}
Write-Host "==> Done"
