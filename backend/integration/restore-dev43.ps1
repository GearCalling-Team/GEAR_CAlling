param([switch]$BE22F)
$flags = @()
if ($BE22F) { $flags += "--be22f" }
$ErrorActionPreference = 'Stop'
$previousEncoding = $OutputEncoding
$secret = Read-Host 'Dev43 root password (six-schema seed snapshot, read only)' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
try {
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) | node (Join-Path $PSScriptRoot 'restore-dev43.js') @flags
    $result = $LASTEXITCODE
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    $OutputEncoding = $previousEncoding
    $secret.Dispose()
}
exit $result
