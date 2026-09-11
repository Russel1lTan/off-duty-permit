"""Extract only official Windows x64 templates with ZIP CRC verification."""
import io, json, pathlib, zipfile, requests
url="https://github.com/godotengine/godot-builds/releases/download/4.6.1-stable/Godot_v4.6.1-stable_export_templates.tpz"
class RemoteZip(io.RawIOBase):
    def __init__(self):
        self.pos=0
        self.session=requests.Session()
        r=self.session.head(url,allow_redirects=True,timeout=60)
        r.raise_for_status()
        self.url=r.url
        self.size=int(r.headers["Content-Length"])
    def seek(self,offset,whence=0):
        self.pos=offset if whence==0 else self.pos+offset if whence==1 else self.size+offset
        return self.pos
    def tell(self): return self.pos
    def read(self,n=-1):
        n=self.size-self.pos if n<0 else min(n,self.size-self.pos)
        if n<=0:return b""
        r=self.session.get(self.url,headers={"Range":f"bytes={self.pos}-{self.pos+n-1}"},timeout=120)
        r.raise_for_status()
        if r.status_code!=206 or len(r.content)!=n:raise RuntimeError("Server did not honor byte range")
        self.pos+=n
        return r.content
out=pathlib.Path("artifacts/templates")
out.mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile(RemoteZip()) as z:
    found=[]
    for entry in z.infolist():
        if entry.filename.endswith(("windows_release_x86_64.exe","windows_debug_x86_64.exe","version.txt")):
            data=z.read(entry) # zipfile verifies CRC
            target=out/pathlib.Path(entry.filename).name
            target.write_bytes(data)
            found.append({"entry":entry.filename,"size":len(data),"crc32":entry.CRC})
            print(target,len(data),flush=True)
    (out/"source.json").write_text(json.dumps({"url":url,"entries":found},indent=2))
