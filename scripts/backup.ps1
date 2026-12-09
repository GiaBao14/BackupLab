$ErrorActionPreference = "Stop"

# ==========================================
# BACKUP LAB - RESTIC + MINIO
# ==========================================

$BasePath = "D:\BackupLab"
$SourcePath = "$BasePath\source-data"
$RepoPasswordFile = "$BasePath\restic-password.dpapi"
$S3SecretFile = "$BasePath\minio-client\restic-secret.dpapi"
$LogDir = "$BasePath\logs"

$Repository = "s3:http://127.0.0.1:9000/lab-backups/restic-repo"

$Restic = (Get-Command restic -ErrorAction Stop).Source

New-Item -ItemType Directory -Path $LogDir -Force | Out-Null

$LogFile = Join-Path $LogDir (
    "backup-" + (Get-Date -Format "yyyyMMdd-HHmmss") + ".log"
)

# 1. Kiem tra du lieu nguon
if (-not (Test-Path $SourcePath)) {
    throw "Source-data khong ton tai."
}

if (-not (Test-Path "$SourcePath\MANIFEST_SHA256.csv")) {
    throw "Khong tim thay manifest."
}

# 2. Kiem tra MinIO container
$containerState = docker inspect --format '{{.State.Running}}' minio-lab

if ($LASTEXITCODE -ne 0 -or $containerState.Trim() -ne "true") {
    throw "MinIO container chua hoat dong."
}

# 3. Kiem tra cac file mat khau
if (-not (Test-Path $RepoPasswordFile)) {
    throw "Khong tim thay Restic password."
}

if (-not (Test-Path $S3SecretFile)) {
    throw "Khong tim thay MinIO Secret Key."
}

# 4. Giai ma Restic password bang DPAPI
$encRepo = (Get-Content $RepoPasswordFile -Raw).Trim()
$secureRepo = ConvertTo-SecureString -String $encRepo
$ptrRepo = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureRepo)

try {
    $repoPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptrRepo)
}
finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptrRepo)
}

# 5. Giai ma MinIO Secret Key bang DPAPI
$encS3 = (Get-Content $S3SecretFile -Raw).Trim()
$secureS3 = ConvertTo-SecureString -String $encS3
$ptrS3 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureS3)

try {
    $s3Secret = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptrS3)
}
finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptrS3)
}

# 6. Cau hinh Restic
$env:RESTIC_REPOSITORY = $Repository
$env:RESTIC_PASSWORD = $repoPassword
$env:AWS_ACCESS_KEY_ID = "restic-backup"
$env:AWS_SECRET_ACCESS_KEY = $s3Secret
$env:AWS_DEFAULT_REGION = "us-east-1"

try {
    "==========================================" | Tee-Object -FilePath $LogFile
    "BACKUP STARTED: $(Get-Date)" | Tee-Object -FilePath $LogFile -Append
    "Source: $SourcePath" | Tee-Object -FilePath $LogFile -Append

    # 7. Thuc hien backup
    & $Restic -o s3.bucket-lookup=path backup $SourcePath --tag automated --verbose 2>&1 |
        Tee-Object -FilePath $LogFile -Append

    $BackupExitCode = $LASTEXITCODE

    if ($BackupExitCode -ne 0) {
        throw "Backup failed. Exit code: $BackupExitCode"
    }

    "BACKUP SUCCESSFUL: $(Get-Date)" |
        Tee-Object -FilePath $LogFile -Append
}
catch {
    "BACKUP FAILED: $_" | Tee-Object -FilePath $LogFile -Append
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
}