param(
    [Parameter(Mandatory=$true)]
    [string]$SearchString,

    [Parameter(Mandatory=$true)]
    [AllowEmptyString()]
    [string]$ReplaceString,

    [Parameter(Mandatory=$true)]
    [string]$Path,

    # Whitelist of allowed file extensions.
    # Example: ".txt", ".log", ".config"
    # Leave empty (@()) to process ALL files.
    [string[]]$AllowedExtensions = @(".txt", ".log", ".config", ".xml", ".json", ".csv"),

    [switch]$CaseInsensitive,

    [switch]$IncludeHiddenDirs,

    [switch]$IncludeHiddenFiles,
    
    [switch]$ExactMatch,

    [switch]$DryRun
)

# Validate Path
if (-not (Test-Path -Path $Path)) {
    Write-Error "The path '$Path' does not exist."
    exit 1
}
$root = (Resolve-Path -Path $Path).ProviderPath.TrimEnd('\','/')

Write-Host "Starting search in: $root" -ForegroundColor Cyan
if ($ExactMatch) { Write-Host "Match mode: exact match" -ForegroundColor Cyan }
Write-Host "Searching for: '$SearchString'" -ForegroundColor Cyan
Write-Host "Replacing with: '$ReplaceString'" -ForegroundColor Cyan
# Normalize the whitelist: drop blanks, treat *, *.* or .* as "all files"
$allWildcards  = '*', '*.*', '.*'
$cleanExt      = @($AllowedExtensions | ForEach-Object { "$_".Trim() } | Where-Object { $_ })
$matchAllFiles = ($cleanExt.Count -eq 0) -or ($cleanExt | Where-Object { $_ -in $allWildcards })

$normalizedExt = @($cleanExt | ForEach-Object {
    $ext = $_.TrimStart('*')
    if (-not $ext.StartsWith('.')) { $ext = ".$ext" }
    if ($ext -eq '.') { '' }          # '.' or '*.' = files with no extension
    else { $ext.ToLower() }
})

if ($matchAllFiles) {
    Write-Host "Allowed file types: ALL" -ForegroundColor Cyan
} else {
    Write-Host "Allowed file types: $(($normalizedExt | ForEach-Object { if ($_) { $_ } else { '(no extension)' } }) -join ', ')" -ForegroundColor Cyan
}
Write-Host "---------------------------------------------------" -ForegroundColor DarkGray

# Get all files recursively
$gciParams = @{
    Path        = $root
    Recurse     = $true
    File        = $true
    ErrorAction = 'SilentlyContinue'
}
if ($IncludeHiddenFiles -or $IncludeHiddenDirs) { $gciParams.Force = $true }

$files = Get-ChildItem @gciParams

if (-not $matchAllFiles) {
    $files = $files | Where-Object { $normalizedExt -contains $_.Extension.ToLower() }
}

# One regex for counting and replacing, so both always agree
$regexOptions = if ($CaseInsensitive) { [System.Text.RegularExpressions.RegexOptions]::IgnoreCase } else { [System.Text.RegularExpressions.RegexOptions]::None }
$pattern = [regex]::Escape($SearchString)
if ($ExactMatch) {
    # Not preceded or followed by a letter, digit or underscore
    $pattern = "(?<!\w)$pattern(?!\w)"
}
$regex = [regex]::new($pattern, $regexOptions)
$safeReplace = $ReplaceString.Replace('$', '$$')   # make '$' literal in the replacement

$filesChanged = 0
$filesChecked = 0
$noBomUtf8 = [System.Text.UTF8Encoding]::new($false)

:fileLoop foreach ($file in $files) {
    
    # Skip hidden files unless asked for
    if (-not $IncludeHiddenFiles -and ($file.Attributes -band [IO.FileAttributes]::Hidden)) { continue }

    # Skip files that sit under a hidden folder unless asked for
    if (-not $IncludeHiddenDirs) {
        $dir = $file.Directory
        while ($dir -and $dir.FullName.TrimEnd('\','/') -ne $root) {
            if ($dir.Attributes -band [IO.FileAttributes]::Hidden) { continue fileLoop }
            $dir = $dir.Parent
        }
    }

    $filesChecked++

    # Read file, remembering its encoding (BOM-detected; falls back to UTF-8 without BOM)
    try {
        $reader = [System.IO.StreamReader]::new($file.FullName, $noBomUtf8, $true)
        try {
            $content  = $reader.ReadToEnd()
            $encoding = $reader.CurrentEncoding
        } finally {
            $reader.Dispose()
        }
    } catch {
        Write-Warning "Could not read: $($file.FullName) - $_"
        continue
    }
    

    if ([string]::IsNullOrEmpty($content)) { continue }

    $matchCount = $regex.Matches($content).Count
    if ($matchCount -eq 0) { continue }

    Write-Host "Found $matchCount match(es) in: $($file.FullName)" -ForegroundColor Yellow

    if ($DryRun) {
        Write-Host "  [DRY RUN] Would replace string here." -ForegroundColor DarkGray
        continue
    }

    try {
        $newContent = $regex.Replace($content, $safeReplace)
        [System.IO.File]::WriteAllText($file.FullName, $newContent, $encoding)
        Write-Host "  -> Replaced successfully." -ForegroundColor Green
        $filesChanged++
    }
    catch {
        Write-Warning "  -> Error writing to file: $_"
    }
}

Write-Host "---------------------------------------------------" -ForegroundColor DarkGray
Write-Host "Summary: Checked $filesChecked files."
if ($DryRun) {
    Write-Host "DRY RUN complete. No files were modified." -ForegroundColor Magenta
} else {
    Write-Host "Total files modified: $filesChanged" -ForegroundColor Green
}