# BE-21B. Run only against the local Dev43 container.
$ErrorActionPreference = 'Stop'
$previousEncoding = $OutputEncoding
$secret = Read-Host 'MySQL root password for local Dev43' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
try {
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) | node (Join-Path $PSScriptRoot 'run.mjs') --apply
    $result = $LASTEXITCODE
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    $secret.Dispose()
    $OutputEncoding = $previousEncoding
}
exit $result
