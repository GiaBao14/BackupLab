# BackupLab - Automated Backup and Restore Drill

## 1. Gioi thieu

BackupLab la mo hinh thu nghiem sao luu va khoi phuc du lieu tu dong,
su dung Restic ket hop MinIO S3-compatible Object Storage.

Muc tieu la thuc hien backup, kiem tra tinh toan ven repository,
dien tap khoi phuc va doi chieu SHA-256.

Du lieu thu nghiem duoc tao tu dong va khong chua du lieu ca nhan that.

## 2. Cong nghe

- Windows 11
- PowerShell
- Python 3
- Restic 0.20.0
- MinIO S3-compatible Object Storage
- Docker Desktop
- Windows Task Scheduler
- SHA-256

## 3. Chuc nang da trien khai

1. Tao bo du lieu thu nghiem tong hop.
2. Tao manifest SHA-256 cho du lieu.
3. Backup du lieu bang Restic len MinIO.
4. Tao snapshot va ho tro incremental backup.
5. Kiem tra repository bang Restic check --read-data.
6. Khoi phuc snapshot vao thu muc rieng.
7. Xac minh file khoi phuc va doi chieu SHA-256.
8. Ghi log cho qua trinh backup va restore drill.
9. Dang ky lich backup hang ngay.
10. Dang ky lich restore drill hang tuan.

## 4. Cau truc source code

```text
BackupLab/
├── generate_lab_data.py
├── scripts/
│   ├── backup.ps1
│   └── restore-drill.ps1
├── config/
│   └── restic-policy.json
├── docs/
│   ├── architecture.md
│   └── experiment-results.md
├── README.md
└── .gitignore
```

## 5. Moi truong chay thu hien tai

Cac script hien tai su dung duong dan co dinh D:\BackupLab.
De chay dung ma nguon hien tai, dat project tai D:\BackupLab.

MinIO S3 API: http://127.0.0.1:9000
Bucket: lab-backups
Restic repository: restic-repo

Can chuan bi MinIO, Restic, Docker Desktop va tai khoan MinIO
co quyen truy cap bucket truoc khi chay backup.

Cac file mat khau DPAPI duoc tao rieng tren may chay.
Khong dua mat khau, Secret Key hoac file DPAPI len GitHub.

## 6. Chay chuong trinh

Tao du lieu mau:

```powershell
py .\generate_lab_data.py
```

Backup:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\backup.ps1"
```

Restore drill:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\restore-drill.ps1"
```

## 7. Ket qua thu nghiem

Bo du lieu mau: 5.000 GiB, 34 file.

- Backup day du dau tien: 3 phut 01 giay.
- Incremental backup: 34 file khong thay doi, khong phat sinh data blob moi.
- Repository check: 301/301 pack, khong phat hien loi.
- Restore drill: 34/34 file duoc xac minh.
- Doi chieu SHA-256: 34/34 file trung khop.

Chi tiet xem trong docs/experiment-results.md.

## 8. Gioi han hien tai

Day la prototype thu nghiem tren mot may Windows, MinIO chay
standalone voi mot data drive.

Hien tai chua trien khai:
- Cloud Object Storage ben ngoai.
- Kien truc nhieu may chu va du phong nhieu dia.
- Ansible deployment automation.

Vi vay, khong xem mo hinh hien tai la he thong 3-2-1 hoan chinh
hoac nen tang disaster recovery production.

Cac so lieu la ket qua trong moi truong thu nghiem hien tai,
khong phai cam ket hieu nang tren moi he thong.

## 9. Bao mat

- Khong commit file *.dpapi.
- Khong commit MinIO credentials.
- Khong commit Restic repository password.
- Khong commit du lieu backup hoac MinIO data.
- Khong cong khai MinIO Server ra Internet.

## 10. Lich tu dong

- Backup: hang ngay luc 21:00.
- Restore drill: Chu nhat hang tuan luc 22:00.

Task Scheduler yeu cau may tinh hoat dong, tai khoan Windows
dang nhap va MinIO/Docker san sang.
