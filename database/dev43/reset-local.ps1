# Explicit manual operation only. Not called by checkout, seed or startup.
param([Parameter(Mandatory=$true)][string]$Backup)
$ErrorActionPreference = 'Stop'
$oldEncoding = $OutputEncoding
$one = Read-Host 'New password for Dev43 root@localhost' -AsSecureString
$two = Read-Host 'Confirm new password' -AsSecureString
$a = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($one)
$b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($two)
try {
    $OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    @([Runtime.InteropServices.Marshal]::PtrToStringBSTR($a)
      [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b)) | node (Join-Path $PSScriptRoot 'reset-local.mjs') $Backup
    $result = $LASTEXITCODE
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($a)
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b)
    $one.Dispose()
    $two.Dispose()
    $OutputEncoding = $oldEncoding
}
exit $result
