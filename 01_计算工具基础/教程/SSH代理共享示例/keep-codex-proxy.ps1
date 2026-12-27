# Windows SSH 反向隧道守护脚本
# 前提：按学习笔记配置 lab-proxy-tunnel 并验证无交互密钥登录。
$ErrorActionPreference = 'Stop'
$taskMutex = New-Object System.Threading.Mutex($false, 'Local\LearningProxy17890Tunnel')
if (-not $taskMutex.WaitOne(0)) { exit 0 }
$taskLog = Join-Path $PSScriptRoot 'codex-proxy.log'
$taskSshLog = Join-Path $PSScriptRoot 'codex-proxy-ssh.log'
function Write-TunnelLog([string]$message) {
    if ((Test-Path $taskLog) -and (Get-Item $taskLog).Length -gt 1048576) {
        Move-Item -LiteralPath $taskLog -Destination ($taskLog + '.old') -Force
    }
    Add-Content -LiteralPath $taskLog -Value ((Get-Date -Format o) + ' ' + $message)
}
try {
    Write-TunnelLog 'Tunnel supervisor started; remote 17890 -> local 7890.'
    while ($true) {
        $taskClient = New-Object System.Net.Sockets.TcpClient
        try {
            $taskConnect = $taskClient.ConnectAsync('127.0.0.1', 7890)
            if (-not $taskConnect.Wait(2000) -or -not $taskClient.Connected) { throw 'FlClash unavailable' }
        } catch {
            $taskClient.Dispose()
            Start-Sleep -Seconds 10
            continue
        }
        $taskClient.Dispose()
        Write-TunnelLog 'Starting SSH reverse tunnel.'
        $taskChild = Start-Process -FilePath "$env:WINDIR\System32\OpenSSH\ssh.exe" -ArgumentList '-N','-T','lab-proxy-tunnel' -WindowStyle Hidden -RedirectStandardError $taskSshLog -PassThru
        $taskChild.WaitForExit()
        Write-TunnelLog ('SSH exited; retrying in 10 seconds. PID=' + $taskChild.Id)
        Start-Sleep -Seconds 10
    }
} finally {
    $taskMutex.ReleaseMutex()
    $taskMutex.Dispose()
}
