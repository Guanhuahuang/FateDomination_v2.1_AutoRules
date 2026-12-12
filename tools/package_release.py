"""Package current Fate/Domination AutoRules project (source + tools + README + playable save) into a release .zip archive."""
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BACKUP_DIR = os.path.join(ROOT, "backups")
OUT_ZIP = os.path.join(BACKUP_DIR, "FateDomination_v2.1_AutoRules.zip")


def main():
    os.makedirs(BACKUP_DIR, exist_ok=True)
    added_files = 0

    with zipfile.ZipFile(OUT_ZIP, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for rel_file in ("README.md", "config.json"):
            full = os.path.join(ROOT, rel_file)
            if os.path.exists(full):
                zf.write(full, rel_file)
                added_files += 1

        for folder in ("src", "tools", "dist"):
            fdir = os.path.join(ROOT, folder)
            if not os.path.exists(fdir):
                continue
            for dirpath, _, filenames in os.walk(fdir):
                if "__pycache__" in dirpath:
                    continue
                for fn in sorted(filenames):
                    if fn.endswith(".pyc"):
                        continue
                    full = os.path.join(dirpath, fn)
                    arcname = os.path.relpath(full, ROOT)
                    zf.write(full, arcname)
                    added_files += 1

    # Verify zip integrity
    with zipfile.ZipFile(OUT_ZIP, "r") as zf:
        bad = zf.testzip()
        assert bad is None, f"Corrupt entry in zip: {bad}"
        names = zf.namelist()

    print(f"[package] Created {OUT_ZIP}")
    print(f"[package] Archive size: {os.path.getsize(OUT_ZIP):,} bytes ({added_files} files verified OK)")
    for n in names:
        print(f"  - {n}")


if __name__ == "__main__":
    main()
