$apps = @(
  'Microsoft.3DBuilder',
  'Microsoft.Microsoft3DViewer',
  'Microsoft.BingFinance',
  'Microsoft.BingNews',
  'Microsoft.BingSports',
  'Microsoft.BingWeather',
  'Microsoft.GetHelp',
  'Microsoft.Getstarted',
  'Microsoft.Messaging',
  'Microsoft.MicrosoftOfficeHub',
  'Microsoft.MicrosoftSolitaireCollection',
  'Microsoft.MixedReality.Portal',
  'Microsoft.Office.OneNote',
  'Microsoft.OneConnect',
  'Microsoft.People',
  'Microsoft.Print3D',
  'Microsoft.SkypeApp',
  'Microsoft.Wallet',
  'Microsoft.WindowsAlarms',
  'Microsoft.WindowsCamera',
  'Microsoft.windowscommunicationsapps',
  'Microsoft.WindowsFeedbackHub',
  'Microsoft.WindowsMaps',
  'Microsoft.WindowsSoundRecorder',
  'Microsoft.Xbox.TCUI',
  'Microsoft.XboxApp',
  'Microsoft.XboxGameOverlay',
  'Microsoft.XboxGamingOverlay',
  'Microsoft.XboxIdentityProvider',
  'Microsoft.XboxSpeechToTextOverlay',
  'Microsoft.YourPhone',
  'Microsoft.ZuneMusic',
  'Microsoft.ZuneVideo',
  'Microsoft.549981C3F5F10',
  'Clipchamp.Clipchamp',
  'Disney.*',
  'SpotifyAB.*',
  'king.com.*'
)

foreach ($app in $apps) {
  Write-Host "Removing $app..." -ForegroundColor Yellow
  Get-AppxPackage -Name $app -AllUsers | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
  Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -like $app } | Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue
}

Write-Host "Disabling Consumer Features (prevent auto-installing suggested apps)..." -ForegroundColor Cyan
New-Item -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' -Force | Out-Null
Set-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' -Name 'DisableWindowsConsumerFeatures' -Value 1 -Type DWord

Write-Host "Removing OneDrive..." -ForegroundColor Cyan
Stop-Process -Name OneDrive -Force -ErrorAction SilentlyContinue
$od64 = "$env:SystemRoot\SysWOW64\OneDriveSetup.exe"
$od32 = "$env:SystemRoot\System32\OneDriveSetup.exe"
if (Test-Path $od64) { Start-Process $od64 "/uninstall" -Wait }
elseif (Test-Path $od32) { Start-Process $od32 "/uninstall" -Wait }

Write-Host "Debloat Complete! Windows is clean and light." -ForegroundColor Green
