# BE-21B. Run only against the local Dev43 container.
param([switch]$CheckOnly)
$mode = if ($CheckOnly) { '--check' } else { '--apply' }
$ErrorActionPreference = 'Stop'
$previousEncoding = $OutputEncoding
$secret = Read-Host 'Existing local MySQL root password (not gear_dev)' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
try {
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) | node (Join-Path $PSScriptRoot 'run.mjs') $mode
    $result = $LASTEXITCODE
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    $secret.Dispose()
    $OutputEncoding = $previousEncoding
}
exit $result
