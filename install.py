#!/usr/bin/env python3
"""Install the reviewed Caelestia overlay, with backup and a safe local staging mode."""
import argparse, datetime, os, pathlib, shutil, subprocess, tempfile
P=pathlib.Path
ROOT=P(__file__).resolve().parent
OVERLAY=ROOT/'overlay'
HOME=P.home()
CXX='g++'
def items():
    return sorted((p for p in OVERLAY.rglob('*') if p.is_file() or p.is_symlink()),key=lambda p:str(p))
def copy(p,dest,backup=None):
    rel=p.relative_to(OVERLAY)
    target=dest/rel
    target.parent.mkdir(parents=True,exist_ok=True)
    if not target.parent.resolve().is_relative_to(dest.resolve()):
        raise SystemExit(f"Refusing to write through an out-of-home link: {rel}")
    if os.path.lexists(target):
        if backup:
            bp=backup/rel
            bp.parent.mkdir(parents=True,exist_ok=True)
            shutil.copy2(target,bp,follow_symlinks=False)
        if target.is_symlink() or p.is_symlink():target.unlink()
    if p.is_symlink():
        link=os.readlink(p)
        if P(link).is_absolute():raise SystemExit(f"Absolute source symlink: {rel}")
        target.symlink_to(link)
    else:
        shutil.copy2(p,target)
        if target.suffix in ('.jsonc','.desktop'):
            t=target.read_text()
            if '@HOME@' in t:target.write_text(t.replace('@HOME@',str(dest)))
def compile_engine(dest):
    d=dest/'.config/quickshell/caelestia/modules/appearance'
    flags=subprocess.check_output(['pkg-config','--cflags','--libs','Qt6Core','Qt6Gui'],text=True).split()
    with tempfile.TemporaryDirectory(prefix='puff-build-') as temp:
        exe=P(temp)/'theme-engine'
        subprocess.run([CXX,'-std=c++23','-O2','-fPIC','-no-pie',str(d/'theme.cpp'),'-o',str(exe),*flags,'-lcaelestia'],check=True)
        shutil.copy2(exe,d/'theme-engine')
    subprocess.run([str(d/'theme-engine'),'prepare'],check=True)
def main():
    parser=argparse.ArgumentParser()
    g=parser.add_mutually_exclusive_group()
    g.add_argument('--dry-run',action='store_true',help='show the plan without changes (default)')
    g.add_argument('--stage',type=P,help='copy to an empty staging directory, without building or running any software')
    g.add_argument('--apply',action='store_true',help='install into your current user home, with a backup')
    parser.add_argument('--avatar',action='store_true',help='also set the lock-screen .face link')
    args=parser.parse_args()
    files=items()
    if args.stage:
        dest=args.stage.expanduser().resolve()
        if dest == HOME.resolve() or (dest.exists() and any(dest.iterdir())):raise SystemExit("Use a new, empty staging directory.")
        dest.mkdir(parents=True,exist_ok=True)
        for p in files:copy(p,dest)
        print(f"Staged {len(files)} files in {dest}")
        return
    if not args.apply:
        print(f"DRY RUN: {len(files)} files would be installed; no system changes made.")
        print("Existing files will be backed up; the current wallpaper will be preserved.")
        print("Run --apply only after reviewing the overlay.")
        return
    for cmd in ('qs','caelestia','hyprctl',CXX,'pkg-config'):
        if not shutil.which(cmd):raise SystemExit(f"Missing dependency: {cmd}")
    if not (HOME/'.config/quickshell/caelestia/shell.qml').exists():
        raise SystemExit("Install upstream Caelestia first.")
    subprocess.run(['pkg-config','--exists','Qt6Core','Qt6Gui'],check=True)
    backup=HOME/'.local/share/puff-rice-backups'/datetime.datetime.now().strftime('%Y%m%d-%H%M%S')
    backup.mkdir(parents=True,exist_ok=False)
    # Include existing built helper when replacing an earlier installation.
    existing=HOME/'.config/quickshell/caelestia/modules/appearance/theme-engine'
    if existing.exists():
        b=backup/existing.relative_to(HOME);b.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(existing,b)
    for p in files:copy(p,HOME,backup)
    if args.avatar:
        face=HOME/'.face'
        if os.path.lexists(face):
            shutil.copy2(face,backup/'.face',follow_symlinks=False)
            face.unlink()
        face.symlink_to(HOME/'.local/share/heavenly-rice/lock-screen/Heavenly-avatar.mp4')
    print("Backup:",backup)
    compile_engine(HOME)
    print("Installed. Run hyprctl reload and caelestia shell restart -d when ready.")
if __name__=='__main__':main()
