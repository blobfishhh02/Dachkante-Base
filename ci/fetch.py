"""Kleine Helfer fuer ci/build.sh (nur Standardbibliothek)."""
import hashlib, io, json, os, sys, tarfile, urllib.request, zipfile


class Remote(io.RawIOBase):
    """Liest eine Datei ueber HTTP stueckweise, damit nicht das ganze Vorlagenpaket geladen wird."""

    def __init__(self, url):
        head = urllib.request.urlopen(urllib.request.Request(url, method="HEAD"))
        self.url, self.size, self.pos = head.url, int(head.headers["Content-Length"]), 0

    def seekable(self):
        return True

    def readable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, offset, whence=0):
        self.pos = offset + (0 if whence == 0 else self.pos if whence == 1 else self.size)
        return self.pos

    def readinto(self, buffer):
        if self.pos >= self.size:
            return 0
        end = min(self.size, self.pos + len(buffer)) - 1
        request = urllib.request.Request(self.url, headers={"Range": "bytes=%d-%d" % (self.pos, end)})
        data = urllib.request.urlopen(request).read()
        buffer[:len(data)] = data
        self.pos += len(data)
        return len(data)


def unpack(source, names, target):
    os.makedirs(target, exist_ok=True)
    with zipfile.ZipFile(source) as archive:
        for name in names or archive.namelist():
            with archive.open(name) as src, open(os.path.join(target, os.path.basename(name)), "wb") as dst:
                while chunk := src.read(1 << 20):
                    dst.write(chunk)


def runnable(info):
    """tar.gz behaelt das Ausfuehren-Recht, damit man das Spiel nur entpacken und starten muss."""
    info.mode = 0o755 if info.name.endswith(".x86_64") else 0o644
    info.uid = info.gid = 0
    info.uname = info.gname = ""
    return info


def package(build, engine):
    linux = os.path.exists("out/Ledgefire.x86_64")
    if linux:
        with tarfile.open("public/Ledgefire-linux.tar.gz", "w:gz") as archive:
            for name in ("Ledgefire.x86_64", "Ledgefire.pck"):
                archive.add("out/" + name, "Ledgefire/" + name, filter=runnable)
    with zipfile.ZipFile("public/Ledgefire-windows.zip", "w", zipfile.ZIP_DEFLATED) as archive:
        archive.write("out/Ledgefire.exe", "Ledgefire/Ledgefire.exe")
        archive.write("out/Ledgefire.pck", "Ledgefire/Ledgefire.pck")
    with open("public/Ledgefire.pck", "rb") as file:
        digest = hashlib.file_digest(file, "sha256").hexdigest()
    with open("public/version.json", "w") as file:
        info = {"build": int(build), "engine": engine, "pck": "Ledgefire.pck", "sha256": digest,
                   "size": os.path.getsize("public/Ledgefire-windows.zip")}
        info["web"] = os.path.exists("public/play/index.html")
        if linux:
            info["size_linux"] = os.path.getsize("public/Ledgefire-linux.tar.gz")
        json.dump(info, file)


if sys.argv[1] == "zip":
    unpack(sys.argv[2], [], sys.argv[3])
elif sys.argv[1] == "remote":
    unpack(io.BufferedReader(Remote(sys.argv[2]), 1 << 22), sys.argv[4:], sys.argv[3])
else:
    package(sys.argv[2], sys.argv[3])
