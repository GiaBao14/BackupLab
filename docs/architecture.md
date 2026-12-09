# System Architecture

## Data flow

```text
Synthetic Source Data
        |
        v
  Restic Backup
        |
        v
   MinIO S3 API
        |
        v
 lab-backups/restic-repo
        |
        v
 Restic Repository Check
        |
        v
 Restore Drill
        |
        v
 Isolated Restore Folder
        |
        v
 SHA-256 Comparison
        |
        v
 Backup/Restore Logs
```

## Components

- Source Data: bo du lieu tong hop 5 GiB.
- Restic: tao snapshot, incremental backup va restore.
- MinIO: cung cap S3-compatible object storage tai may thu nghiem.
- PowerShell: dieu phoi backup va restore drill.
- SHA-256: doi chieu noi dung file goc va file khoi phuc.
- Task Scheduler: dang ky lich chay tu dong.

## Deployment scope

Ban hien tai chay MinIO va Restic tren cung mot may Windows.
MinIO standalone dang su dung mot data drive, khong co replication
hoac fault tolerance.
