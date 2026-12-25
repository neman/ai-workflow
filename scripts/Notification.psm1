function Show-Notification([string]$title, [string]$text) {
    $payload = Join-Path ([IO.Path]::GetTempPath()) "ado-toast-$([Guid]::NewGuid()).json"
    @{ title = $title; text = $text } | ConvertTo-Json | Set-Content -Path $payload -Encoding utf8
    $toast = @'
$p = Get-Content -Raw -Encoding UTF8 $args[0] | ConvertFrom-Json
[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > $null
[Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] > $null
$esc = { param($s) [Security.SecurityElement]::Escape($s) }
$xml = New-Object Windows.Data.Xml.Dom.XmlDocument
$xml.LoadXml("<toast duration='long'><visual><binding template='ToastGeneric'><text>$(& $esc $p.title)</text><text>$(& $esc $p.text)</text></binding></visual></toast>")
$app = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($app).Show([Windows.UI.Notifications.ToastNotification]::new($xml))
'@
    $script = Join-Path ([IO.Path]::GetTempPath()) "ado-toast-$([Guid]::NewGuid()).ps1"
    Set-Content -Path $script -Value $toast -Encoding utf8BOM
    try { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script $payload | Out-Null }
    finally { Remove-Item $script, $payload -ErrorAction SilentlyContinue }
}

Export-ModuleMember -Function Show-Notification
