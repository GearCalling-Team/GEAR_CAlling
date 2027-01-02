$ErrorActionPreference = 'Stop'
$previousEncoding = $OutputEncoding
$secret = Read-Host 'Dev43 root password (metadata and seed read only)' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
try {
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) | node (Join-Path $PSScriptRoot 'rehearse-dev43.js')
    $result = $LASTEXITCODE
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    $OutputEncoding = $previousEncoding
    $secret.Dispose()
}
exit $result
