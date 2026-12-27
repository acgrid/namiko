# Run on a Windows desktop with Delphi 13 CE. The shutdown test takes 15 seconds.
param(
    [string]$Bds = (Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Embarcadero\Studio\37.0\bin\bds.exe')
)

$ErrorActionPreference = 'Stop'
$source = Split-Path -Parent $PSScriptRoot
$library = Join-Path (Split-Path -Parent $source) 'library\IGDIPlus_7_0'
$work = Join-Path ([IO.Path]::GetTempPath()) ('NamikoRegression-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
Write-Host "Isolated build in $work"
Get-ChildItem -LiteralPath $source -File |
    Where-Object { $_.Extension -in '.pas', '.dfm', '.res', '.dproj' } |
    Copy-Item -Destination $work
Copy-Item -LiteralPath "$library\IGDIPlusEmbedded.pas", "$library\IGDIPlusAPI.inc" -Destination $work
Copy-Item -LiteralPath "$PSScriptRoot\AuditRegression.dpr" -Destination "$work\NamikoDesktop.dpr"

# Use the main project's Win64 Release settings. CE supports builds through the IDE.
$report = Join-Path $work 'NamikoDesktop.err'
$exe = Join-Path $work 'NamikoDesktop.exe'
$ide = Start-Process -FilePath $Bds -WorkingDirectory $work -WindowStyle Hidden -PassThru `
    -ArgumentList @('-ns', '-pDelphi', '-b', """$work\NamikoDesktop.dproj""")
try {
    for ($i = 0; $i -lt 180; $i++) {
        if ($ide.WaitForExit(500)) { break }
        if ((Test-Path -LiteralPath $report) -and
            (Select-String -LiteralPath $report -Pattern 'Elapsed time' -Quiet)) { break }
    }
    $output = Get-Content -LiteralPath $report -Encoding UTF8
    $output | Where-Object { $_ -match '^Building|^Success|^Failed|^\[|Elapsed time' }
    if (($output -notcontains 'Success') -or !(Test-Path -LiteralPath $exe)) {
        throw "Build failed. See $report"
    }
} finally {
    # Only close the dedicated process started above. Some IDE builds stay open after -b.
    if (!$ide.HasExited) {
        $null = $ide.CloseMainWindow()
        if (!$ide.WaitForExit(5000)) { Stop-Process -InputObject $ide }
    }
}

$test = Start-Process -FilePath $exe -ArgumentList '--isolated' -WorkingDirectory $work -WindowStyle Hidden -PassThru
if (!$test.WaitForExit(60000)) {
    Stop-Process -InputObject $test
    throw "Test timed out in $work"
}
$results = Get-Content -LiteralPath "$work\audit.log" -Encoding UTF8
$results
if (($test.ExitCode -ne 0) -or ($results[-1] -ne 'DONE')) {
    throw "Regression failed in $work"
}
Write-Host "$(@($results -match '^PASS ').Count) checks passed"
