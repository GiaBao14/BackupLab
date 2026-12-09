# Experimental Results

Tat ca so lieu duoi day la ket qua chay tren moi truong BackupLab
hien tai voi bo du lieu tong hop 5.000 GiB, gom 34 file.

## 1. Initial full backup

- Snapshot: b66f91d2
- Files: 34
- Data: 5.000 GiB
- Duration: 3 minutes 01 seconds
- Result: Success

## 2. Incremental backup

- Snapshot: 4b27407f
- New files: 0
- Changed files: 0
- Unmodified files: 34
- New data blobs: 0
- Additional repository data: approximately 798 B
- Result: Success

## 3. Repository integrity check

Command: restic check --read-data

- Snapshots checked: 1/1 at the time of test
- Packs read: 301/301
- Errors: 0
- Duration: approximately 53 seconds
- Result: no errors were found

## 4. Restore verification

- Snapshot: 152f7733
- Restored data: 5.000 GiB
- Restore duration: 126.79 seconds
- Files verified by Restic: 34/34
- SHA-256 comparison duration: 46.61 seconds
- Missing files: 0
- Extra files: 0
- Hash mismatches: 0
- Result: RESTORE DRILL PASSED

## 5. Notes

- Restore duration is measured in the current single-machine environment.
- SHA-256 comparison duration is measured separately from restore duration.
- These results are experimental observations, not universal performance guarantees.
- The current prototype does not yet include external cloud object storage
  or Ansible automation.
