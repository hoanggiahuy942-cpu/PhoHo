"""Giải nén dữ liệu thành phố trước khi dựng APK hay chạy thử."""
import gzip,shutil
from pathlib import Path
folder=Path(__file__).parent
src=folder/'hanoi.dat.gz'
dest=folder/'hanoi.dat'
if not dest.exists() or dest.stat().st_mtime<src.stat().st_mtime:
    with gzip.open(src,'rb') as f,dest.open('wb') as out:shutil.copyfileobj(f,out)
