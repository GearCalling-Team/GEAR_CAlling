# Local only. Send the password via stdin, never as an argument or environment variable.
$ErrorActionPreference = 'Stop'
$previousEncoding = $OutputEncoding
$secret = Read-Host 'MySQL gear_dev password' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
try {
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) | node (Join-Path $PSScriptRoot 'dev43.js')
    $result = $LASTEXITCODE
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    $secret.Dispose()
    $OutputEncoding = $previousEncoding
}
exit $result
