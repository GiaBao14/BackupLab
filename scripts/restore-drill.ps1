
$ErrorActionPreference = "Stop"

# ==========================================
# RESTORE DRILL - RESTIC + MINIO
# ==========================================

$BasePath = "D:\BackupLab"
$SourcePath = "$BasePath\source-data"
$RestoreRoot = "$BasePath\restore-drill-output"

$RepoPasswordFile = "$BasePath\restic-password.dpapi"
$S3SecretFile = "$BasePath\minio-client\restic-secret.dpapi"

$LogDir = "$BasePath\logs"
$Repository = "s3:http://127.0.0.1:9000/lab-backups/restic-repo"

$Restic = (Get-Command restic -ErrorAction Stop).Source

New-Item -ItemType Directory -Path $LogDir -Force | Out-Null

$LogFile = Join-Path $LogDir (
    "restore-drill-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".log"
)

$TranscriptStarted = $false

try {
    Start-Transcript -Path $LogFile -Force | Out-Null
    $TranscriptStarted = $true

    $StartedAt = Get-Date

    Write-Host "=========================================="
    Write-Host "RESTORE DRILL STARTED: $StartedAt"
    Write-Host "=========================================="

    # 1. Kiem tra du lieu nguon
    if (-not (Test-Path $SourcePath)) {
        throw "Khong tim thay source-data."
    }

    # 2. Kiem tra MinIO
    $containerState = docker inspect --format '{{.State.Running}}' minio-lab

    if ($LASTEXITCODE -ne 0 -or $containerState.Trim() -ne "true") {
        throw "MinIO container khong hoat dong."
    }

    # 3. Kiem tra mat khau
    if (-not (Test-Path $RepoPasswordFile)) {
        throw "Khong tim thay Restic password."
    }

    if (-not (Test-Path $S3SecretFile)) {
        throw "Khong tim thay MinIO Secret Key."
    }

    # 4. Thu muc restore rieng biet
    $ExpectedPath = [IO.Path]::GetFullPath(
        "D:\BackupLab\restore-drill-output"
    ).TrimEnd('\')

    $ActualPath = [IO.Path]::GetFullPath(
        $RestoreRoot
    ).TrimEnd('\')

    if ($ActualPath -ne $ExpectedPath) {
        throw "Duong dan restore khong hop le."
    }

    # Chi xoa thu muc dau ra rieng cua restore drill
    if (Test-Path -LiteralPath $RestoreRoot) {
        Remove-Item -LiteralPath $RestoreRoot -Recurse -Force
    }

    New-Item -ItemType Directory -Path $RestoreRoot -Force | Out-Null

    # 5. Giai ma Restic password
    $encRepo = (Get-Content $RepoPasswordFile -Raw).Trim()
    $secureRepo = ConvertTo-SecureString $encRepo

    $ptrRepo = [Runtime.InteropServices.Marshal]::SecureStringToBSTR(
        $secureRepo
    )

    try {
        $repoPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR(
            $ptrRepo
        )
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptrRepo)
    }

    # 6. Giai ma MinIO Secret Key
    $encS3 = (Get-Content $S3SecretFile -Raw).Trim()
    $secureS3 = ConvertTo-SecureString $encS3

    $ptrS3 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR(
        $secureS3
    )

    try {
        $s3Secret = [Runtime.InteropServices.Marshal]::PtrToStringBSTR(
            $ptrS3
        )
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptrS3)
    }

    # 7. Cau hinh Restic
    $env:RESTIC_REPOSITORY = $Repository
    $env:RESTIC_PASSWORD = $repoPassword
    $env:AWS_ACCESS_KEY_ID = "restic-backup"
    $env:AWS_SECRET_ACCESS_KEY = $s3Secret
    $env:AWS_DEFAULT_REGION = "us-east-1"

    # 8. Restore snapshot moi nhat
    Write-Host "`nBAT DAU RESTORE SNAPSHOT..."

    $RestoreWatch = [Diagnostics.Stopwatch]::StartNew()

    & $Restic -o s3.bucket-lookup=path restore latest `
        --target $RestoreRoot --verify --verbose

    $RestoreExitCode = $LASTEXITCODE
    $RestoreWatch.Stop()

    if ($RestoreExitCode -ne 0) {
        throw "Restic restore that bai. Exit code: $RestoreExitCode"
    }

    $RestoreSeconds = [Math]::Round(
        $RestoreWatch.Elapsed.TotalSeconds, 2
    )

    Write-Host "`nRESTORE COMPLETED."
    Write-Host "Restore duration: $RestoreSeconds seconds"

    # 9. Xac dinh thu muc du lieu da khoi phuc
    $RestoredSource = Join-Path $RestoreRoot "D\BackupLab\source-data"

    if (-not (Test-Path $RestoredSource)) {
        throw "Khong tim thay thu muc source-data sau restore."
    }

    # 10. Lay danh sach file
    $SourceFiles = @(
        Get-ChildItem -LiteralPath $SourcePath -File -Recurse
    )

    $RestoredFiles = @(
        Get-ChildItem -LiteralPath $RestoredSource -File -Recurse
    )

    Write-Host "`nSOURCE FILES: $($SourceFiles.Count)"
    Write-Host "RESTORED FILES: $($RestoredFiles.Count)"

    # 11. Doi chieu SHA256
    Write-Host "`nSTARTING SHA256 VERIFICATION..."

    $HashWatch = [Diagnostics.Stopwatch]::StartNew()

    $SourceMap = @{}
    $RestoredMap = @{}

    foreach ($file in $SourceFiles) {
        $relative = $file.FullName.Substring(
            $SourcePath.Length
        ).TrimStart('\')

        $SourceMap[$relative] = (
            Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256
        ).Hash
    }

    foreach ($file in $RestoredFiles) {
        $relative = $file.FullName.Substring(
            $RestoredSource.Length
        ).TrimStart('\')

        $RestoredMap[$relative] = (
            Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256
        ).Hash
    }

    $Missing = @()
    $Extra = @()
    $Mismatch = @()

    foreach ($relative in $SourceMap.Keys) {
        if (-not $RestoredMap.ContainsKey($relative)) {
            $Missing += $relative
        }
        elseif ($SourceMap[$relative] -cne $RestoredMap[$relative]) {
            $Mismatch += $relative
        }
    }

    foreach ($relative in $RestoredMap.Keys) {
        if (-not $SourceMap.ContainsKey($relative)) {
            $Extra += $relative
        }
    }

    $HashWatch.Stop()

    $HashSeconds = [Math]::Round(
        $HashWatch.Elapsed.TotalSeconds, 2
    )

    # 12. Bao cao ket qua
    Write-Host "`n========== RESTORE DRILL RESULT =========="

    Write-Host "Original files: $($SourceFiles.Count)"
    Write-Host "Restored files: $($RestoredFiles.Count)"
    Write-Host "Missing files: $($Missing.Count)"
    Write-Host "Extra files: $($Extra.Count)"
    Write-Host "Hash mismatches: $($Mismatch.Count)"

    Write-Host "Restore duration: $RestoreSeconds seconds"
    Write-Host "SHA256 duration: $HashSeconds seconds"

    if (
        $Missing.Count -eq 0 -and
        $Extra.Count -eq 0 -and
        $Mismatch.Count -eq 0 -and
        $SourceFiles.Count -eq $RestoredFiles.Count
    ) {
        Write-Host "`nRESTORE DRILL PASSED."
        Write-Host "ALL FILES VERIFIED SUCCESSFULLY."
    }
    else {
        throw "RESTORE DRILL FAILED. Du lieu khong khop."
    }
}
catch {
    Write-Host "`nRESTORE DRILL FAILED:"
    Write-Host $_
    throw
}
finally {
    # Xoa thong tin dang nhap khoi environment
    $env:RESTIC_REPOSITORY = $null
    $env:RESTIC_PASSWORD = $null
    $env:AWS_ACCESS_KEY_ID = $null
    $env:AWS_SECRET_ACCESS_KEY = $null
    $env:AWS_DEFAULT_REGION = $null

    Remove-Variable repoPassword, s3Secret -ErrorAction SilentlyContinue

    if ($TranscriptStarted) {
        Stop-Transcript | Out-Null
    }
}
