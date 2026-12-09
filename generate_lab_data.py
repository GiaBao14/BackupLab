
from pathlib import Path
import csv
import hashlib
import json
import random
import sys

# ==========================================
# CAU HINH BO DU LIEU THUC NGHIEM
# ==========================================

ROOT = Path(r"D:\BackupLab\source-data")

TARGET_BYTES = 5 * 1024**3
FILE_SIZE = 256 * 1024**2
CHUNK_SIZE = 4 * 1024**2
SEED = 20261209

rng = random.Random(SEED)


def write_text(relative_path, content):
    path = ROOT / relative_path
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")
    return path


def create_small_dataset():
    print("[1/3] Creating laboratory sample files...")

    write_text(
        "README.md",
        """# Laboratory Server Synthetic Dataset

This dataset is generated for backup and recovery experiments.

All records are fictional.
No real personal information is included.

Categories:
- Source code
- Database samples
- Server configuration
- Application logs
- Synthetic binary data
"""
    )

    write_text(
        "source-code/app.py",
        '''def get_server_status():
    return {
        "service": "laboratory-server",
        "status": "running"
    }


def list_lab_resources():
    return ["database", "software", "computers"]
'''
    )

    write_text(
        "source-code/backup_service.py",
        '''def create_backup(source_path):
    print("Preparing laboratory backup:", source_path)


def verify_backup(snapshot_id):
    return {
        "snapshot": snapshot_id,
        "verified": True
    }
'''
    )

    write_text(
        "source-code/requirements.txt",
        "python>=3.10\n"
    )

    # Synthetic user database
    users_path = ROOT / "database/lab_users.csv"
    users_path.parent.mkdir(parents=True, exist_ok=True)

    with users_path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["user_id", "username", "role", "status"])

        for i in range(1, 501):
            writer.writerow([
                i,
                f"labuser{i:04d}",
                ["student", "staff", "admin"][i % 3],
                "active"
            ])

    # Synthetic computer inventory
    computers_path = ROOT / "database/lab_computers.csv"

    with computers_path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow([
            "computer_id", "hostname", "ip_address",
            "operating_system", "status"
        ])

        for i in range(1, 101):
            writer.writerow([
                i,
                f"LAB-PC-{i:03d}",
                f"10.10.0.{i}",
                "Windows 11",
                "online" if i % 2 == 0 else "offline"
            ])

    software = []

    for i in range(1, 101):
        software.append({
            "software_id": f"SW{i:04d}",
            "name": f"Laboratory Software {i}",
            "version": "1.0",
            "category": ["Development", "Office", "Network"][i % 3],
            "status": "installed"
        })

    write_text(
        "database/software.json",
        json.dumps(software, indent=2, ensure_ascii=False)
    )

    write_text(
        "database/schema.sql",
        """-- Synthetic laboratory database schema

CREATE TABLE lab_users (
    user_id INTEGER PRIMARY KEY,
    username VARCHAR(50),
    role VARCHAR(20),
    status VARCHAR(20)
);

CREATE TABLE lab_computers (
    computer_id INTEGER PRIMARY KEY,
    hostname VARCHAR(50),
    ip_address VARCHAR(30),
    operating_system VARCHAR(50)
);

CREATE TABLE software (
    software_id INTEGER PRIMARY KEY,
    software_name VARCHAR(100),
    version VARCHAR(20)
);
"""
    )

    # Configuration samples - no real credentials
    write_text(
        "configuration/server.yml",
        """server:
  hostname: laboratory-server
  environment: testing
  operating_system: Windows 11
  backup_enabled: true

storage:
  local_backend: minio
  cloud_backend: s3
  encryption: enabled

security:
  use_synthetic_data: true
  credentials: managed_separately
"""
    )

    write_text(
        "configuration/backup-policy.json",
        json.dumps({
            "backup_type": "snapshot",
            "schedule": "daily",
            "restore_drill": "weekly",
            "integrity_check": "sha256",
            "retention_days": 30
        }, indent=2)
    )


    # Synthetic application logs
    logs_path = ROOT / "logs" / "system.log"
    logs_path.parent.mkdir(parents=True, exist_ok=True)

    with logs_path.open("w", encoding="utf-8") as f:
        for i in range(1, 3001):
            f.write(
                f"2026-12-01T00:{i % 60:02d}:00Z "
                f"INFO service=lab-app "
                f"event=synthetic_event_{i:05d} "
                f"status=success\n"
            )

    access_path = ROOT / "logs" / "access.log"

    with access_path.open("w", encoding="utf-8") as f:
        for i in range(1, 2001):
            f.write(
                f"192.0.2.{(i % 200) + 1} "
                f"GET /laboratory/resource/{i} "
                f"200 synthetic-user-{i:04d}\n"
            )


    write_text(
        "documents/lab-description.txt",
        """LABORATORY SERVER

Purpose:
- Store software development resources.
- Manage laboratory computers.
- Store synthetic database samples.
- Support backup and recovery experiments.

Data classification:
Synthetic test data only.
"""
    )


def create_large_files(records):
    print("[2/3] Generating synthetic binary data...")

    used = sum(
        p.stat().st_size
        for p in ROOT.rglob("*")
        if p.is_file()
    )

    remaining = TARGET_BYTES - used

    if remaining <= 0:
        raise RuntimeError("Small dataset exceeds target size.")

    folder = ROOT / "synthetic-files/datasets"
    folder.mkdir(parents=True, exist_ok=True)

    file_number = 1

    while remaining > 0:
        current_size = min(FILE_SIZE, remaining)

        path = folder / f"lab_dataset_{file_number:03d}.dat"
        digest = hashlib.sha256()

        with path.open("wb") as f:
            written = 0

            while written < current_size:
                block_size = min(
                    CHUNK_SIZE,
                    current_size - written
                )

                block = rng.randbytes(block_size)

                f.write(block)
                digest.update(block)

                written += block_size

        records.append({
            "relative_path": path.relative_to(ROOT).as_posix(),
            "size_bytes": current_size,
            "sha256": digest.hexdigest()
        })

        remaining -= current_size

        print(
            f"Created {path.name}: "
            f"{current_size / 1024**2:.2f} MiB"
        )

        file_number += 1

    print("[2/3] Binary data generation completed.")


def create_manifest(records):
    print("[3/3] Creating SHA-256 manifest...")

    known = {item["relative_path"] for item in records}

    for path in sorted(ROOT.rglob("*")):
        if not path.is_file():
            continue

        relative = path.relative_to(ROOT).as_posix()

        if relative in known:
            continue

        digest = hashlib.sha256()

        with path.open("rb") as f:
            for block in iter(lambda: f.read(CHUNK_SIZE), b""):
                digest.update(block)

        records.append({
            "relative_path": relative,
            "size_bytes": path.stat().st_size,
            "sha256": digest.hexdigest()
        })

    manifest = ROOT / "MANIFEST_SHA256.csv"

    with manifest.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(
            f,
            fieldnames=["relative_path", "size_bytes", "sha256"]
        )
        writer.writeheader()
        writer.writerows(sorted(
            records,
            key=lambda item: item["relative_path"]
        ))

    print("Manifest created:", manifest)


def main():
    print("=" * 55)
    print("LABORATORY SERVER DATA GENERATOR")
    print("=" * 55)

    if ROOT.exists() and any(ROOT.iterdir()):
        print("ERROR: Source directory already contains files.")
        print("Please do not overwrite existing experimental data.")
        print("Directory:", ROOT)
        sys.exit(1)

    ROOT.mkdir(parents=True, exist_ok=True)

    records = []

    create_small_dataset()
    create_large_files(records)
    create_manifest(records)

    actual_bytes = sum(
        p.stat().st_size
        for p in ROOT.rglob("*")
        if p.is_file() and p.name != "MANIFEST_SHA256.csv"
    )

    print("\n" + "=" * 55)
    print("DATASET GENERATION SUCCESSFUL")
    print("=" * 55)
    print("Location:", ROOT)
    print("Data files:", len(records))
    print("Data size:", f"{actual_bytes / 1024**3:.4f} GiB")
    print("Manifest: MANIFEST_SHA256.csv")
    print("All records are synthetic.")
    print("=" * 55)


if __name__ == "__main__":
    main()
