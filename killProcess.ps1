<# killProcess.ps1 - kill (and optionally delete) a process by name or PID #>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Alias('p')][int[]]$Id,
    [Alias('n')][string]$Name,
    [Alias('c')][switch]$Check,
    [Alias('k')][switch]$Kill,
    [Alias('d')][switch]$Delete
)

if (-not $Id -and -not $Name) { throw 'No -Name (-n) or -Id (-p) given.' }
if (-not ($Check -or $Kill -or $Delete)) { $Kill = $true }

$Name  = $Name -replace '\.exe$', ''
$procs = @(
    if ($Id)   { Get-Process -Id   $Id   -ErrorAction SilentlyContinue }
    if ($Name) { Get-Process -Name $Name -ErrorAction SilentlyContinue }
) | Sort-Object Id -Unique

if (-not $procs) { Write-Warning 'No matching process.'; exit 1 }

if ($Check) { $procs | Format-Table Id, ProcessName, Path -AutoSize }

if ($Kill -or $Delete) {
    $paths = $procs.Path | Where-Object { $_ } | Sort-Object -Unique   # read paths before killing
    $procs | Stop-Process -Force -PassThru |
        ForEach-Object { "killed $($_.ProcessName) ($($_.Id))" }

    if ($Delete) {
        $procs | Wait-Process -Timeout 5 -ErrorAction SilentlyContinue  # let file locks release
        foreach ($p in $paths) { Remove-Item -LiteralPath $p -Force }
    }
}
