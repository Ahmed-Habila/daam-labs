param(
  [Parameter(Mandatory = $true)]
  [string]$LanIp
)

$ErrorActionPreference = 'Stop'

$ipAddress = [System.Net.IPAddress]::Parse($LanIp)
if ($ipAddress.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) {
  throw "Provide the computer's IPv4 address from ipconfig."
}

$openssl = Get-Command openssl -ErrorAction Stop
$opensslInstallDirectory = Split-Path -Parent (
  Split-Path -Parent $openssl.Source
)
$opensslConfigCandidates = @(
  (Join-Path $opensslInstallDirectory 'ssl\openssl.cnf'),
  (Join-Path $opensslInstallDirectory 'etc\openssl\openssl.cnf'),
  (Join-Path $opensslInstallDirectory 'share\openssl\openssl.cnf')
)
$opensslDirectoryOutput = & $openssl.Source version -d
if ($opensslDirectoryOutput -match 'OPENSSLDIR:\s*"([^"]+)"') {
  $opensslConfigCandidates += Join-Path $Matches[1] 'openssl.cnf'
}

if ($env:OPENSSL_CONF) {
  if (-not (Test-Path -LiteralPath $env:OPENSSL_CONF -PathType Leaf)) {
    throw "OPENSSL_CONF does not point to a readable configuration file: $env:OPENSSL_CONF"
  }
  $opensslConfig = $env:OPENSSL_CONF
} else {
  $opensslConfig = $opensslConfigCandidates |
    Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
    Select-Object -First 1
}
if (-not $opensslConfig) {
  throw 'Could not find openssl.cnf. Set OPENSSL_CONF to the configuration file for this OpenSSL installation.'
}

$certificateDirectory = Join-Path (Split-Path -Parent $PSScriptRoot) 'certs\local-dev'
New-Item -ItemType Directory -Force -Path $certificateDirectory | Out-Null

$caKey = Join-Path $certificateDirectory 'rootCA.key'
$caCertificate = Join-Path $certificateDirectory 'rootCA.crt'
$serverKey = Join-Path $certificateDirectory 'server.key'
$serverRequest = Join-Path $certificateDirectory 'server.csr'
$serverCertificate = Join-Path $certificateDirectory 'server.crt'
$extensionsFile = Join-Path $certificateDirectory 'server.ext'

& $openssl.Source req -config $opensslConfig `
  -x509 -newkey rsa:4096 -sha256 -days 3650 -nodes `
  -keyout $caKey -out $caCertificate `
  -subj '/CN=DAAM Local Development Root CA' `
  -addext 'basicConstraints=critical,CA:TRUE' `
  -addext 'keyUsage=critical,keyCertSign,cRLSign'
if ($LASTEXITCODE -ne 0) { throw 'Could not create the local development CA.' }

& $openssl.Source genrsa -out $serverKey 2048
if ($LASTEXITCODE -ne 0) { throw 'Could not create the local server key.' }

& $openssl.Source req -config $opensslConfig `
  -new -key $serverKey -out $serverRequest `
  -subj "/CN=$($ipAddress.ToString())"
if ($LASTEXITCODE -ne 0) { throw 'Could not create the local server request.' }

@"
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
subjectAltName=IP:$($ipAddress.ToString()),IP:10.0.2.2,IP:127.0.0.1,DNS:localhost
"@ | Set-Content -Path $extensionsFile -Encoding ascii

& $openssl.Source x509 -req -in $serverRequest `
  -CA $caCertificate -CAkey $caKey -CAcreateserial `
  -out $serverCertificate -days 397 -sha256 -extfile $extensionsFile
if ($LASTEXITCODE -ne 0) { throw 'Could not sign the local server certificate.' }

$projectDirectory = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$flutterCertificateDirectory = Join-Path `
  $projectDirectory 'tp3_frontend\assets\local-dev'
New-Item -ItemType Directory -Force -Path $flutterCertificateDirectory |
  Out-Null
$flutterCertificate = Join-Path $flutterCertificateDirectory 'rootCA.crt'
Copy-Item -LiteralPath $caCertificate -Destination $flutterCertificate -Force

Write-Output "Server certificate: $serverCertificate"
Write-Output "Install this CA certificate on the phone: $caCertificate"
Write-Output "Flutter debug trust asset: $flutterCertificate"
Write-Output 'Never copy rootCA.key or server.key to the phone or commit them.'
