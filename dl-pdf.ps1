# dl-pdf.ps1 —— 下载 PDF（跳过证书吊销检查，WebClient 可靠，规避 curl 两个 bug）
# 用法：powershell -File dl-pdf.ps1 -Url "https://..." -Out "C:\path\out.pdf"
param(
  [Parameter(Mandatory=$true)][string]$Url,
  [Parameter(Mandatory=$true)][string]$Out
)
[System.Net.ServicePointManager]::ServerCertificateValidationCallback = {$true}
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12 -bor [System.Net.SecurityProtocolType]::Tls11 -bor [System.Net.SecurityProtocolType]::Tls
$wc = New-Object System.Net.WebClient
$wc.Headers.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120.0 Safari/537.36")
try {
  $wc.DownloadFile($Url, $Out)
  $size = (Get-Item $Out).Length
  $head = [System.Text.Encoding]::ASCII.GetString([System.IO.File]::ReadAllBytes($Out)[0..4])
  Write-Output "OK  $size bytes  头部[$head]  ->  $Out"
} catch {
  Write-Output "FAIL: $($_.Exception.Message)"
}
