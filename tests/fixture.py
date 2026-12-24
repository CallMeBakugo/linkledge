"""Disposable HTTP services for the native UI integration test."""
import struct
import zlib
import json
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlsplit, parse_qs

folders = [
    {"id": i, "ownerId": 1, "name": name}
    for i, name in enumerate(["Design library", "Field notes", "Reading list"], 1)
]
examples = [
    ("A field guide to old-growth forests", "forest.example","Forestry", 2),
    ("Mapping the night sky", "atlas.example","Astronomy", 2),
    ("Tools for a quieter desktop", "journal.example","Software", 3),
    ("The art of a good annotation", "reading.example","Writing", 3),
    ("Wayfinding in public spaces", "studio.example","Typography", 1),
    ("Notes on variable type", "type.example","Typography", 1),
    ("Designing a personal reading index", "notebook.example","Research", 1),
]
rows = {}
for i, (title, domain, tag, fid) in enumerate(examples, 1):
    rows[i] = dict(id=i, url=f"https://{domain}/notes/{i}", name=title,
        description="A practical approach to organizing reading notes, building a shared vocabulary, and finding earlier ideas again." if i==7 else f"Notes on {title.lower()}.",
        tags=[{"name":tag},{"name":"Reference"}], collection=folders[fid-1],
        type="url", createdAt="2026-05-14T13:00:00Z")
# The first two entries are used to verify a review queue without touching other links.
folders.append({"id":4,"ownerId":1,"name":"Unorganized"})
for i in (1,2):
    rows[i]["collection"]=folders[3]
rows[3]["tags"]=[]
for i in (5,7):
    rows[i]["readable"]=f"archives/{i}_readability.json"
rows[6]["monolith"]="archives/6.html"
rows[7].update(pdf="archives/7.pdf",image="archives/7.png")

def sample_pdf():
    stream=b"BT /F1 12 Tf 20 150 Td (Archived note) Tj ET"
    items=[b"<< /Type /Catalog /Pages 2 0 R >>",b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 200] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
        b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
        b"<< /Length %d >>\nstream\n"%len(stream)+stream+b"\nendstream"]
    data=b"%PDF-1.4\n"
    offsets=[]
    for i,item in enumerate(items,1):
        offsets.append(len(data))
        data+=b"%d 0 obj\n"%i+item+b"\nendobj\n"
    xref=len(data)
    return data+b"xref\n0 6\n0000000000 65535 f \n"+b"".join(b"%010d 00000 n \n"%n for n in offsets)+b"trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n"%xref

class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass
    def send_json(self, body, code=200):
        data=json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type","application/json")
        self.send_header("Content-Length",str(len(data)))
        self.end_headers()
        self.wfile.write(data)
    def route(self):
        url=urlsplit(self.path)
        path=url.path
        if path.startswith("/api/"):
            if self.headers.get("Authorization") not in ("Bearer test-token", "Bearer second-token"):
                return self.send_json({"response":"Invalid token"},401)
        elif self.headers.get("Authorization")!="Bearer model-token":
            return self.send_json({"error":{"message":"Wrong model credentials"}},401)
        method=self.command
        body=json.loads(self.rfile.read(int(self.headers.get("Content-Length",0))) or b"{}")
        if path.startswith("/api/v1/archives/"):
            i=int(path.rsplit("/",1)[1]); fmt=int(parse_qs(url.query)["format"][0])
            if fmt==3 and i in (5,7):
                content=("<p>Collect reading notes by topic.</p><p>Disconnect the television from the internet to keep viewing habits private.</p>"
                         if i==7 else "<p>Choose legible typography for wayfinding signs.</p>")
                return self.send_json({"title":rows[i]["name"],"content":content})
            if (i,fmt)==(6,4): data=b"<html><body><p>Variable fonts have adjustable axes.</p></body></html>"; mime="text/html"
            elif (i,fmt)==(7,2): data=sample_pdf(); mime="application/pdf"
            elif (i,fmt)==(7,0):
                def chunk(kind,value):
                    return struct.pack(">I",len(value))+kind+value+struct.pack(">I",zlib.crc32(kind+value))
                data=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",1,1,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(b"\x00\xf0\x80\x40"))+chunk(b"IEND",b""); mime="image/png"
            else: return self.send_json({"response":"Missing"},404)
            self.send_response(200); self.send_header("Content-Type",mime); self.send_header("Content-Length",str(len(data))); self.end_headers(); self.wfile.write(data); return
        if path=="/api/v1/collections":
            if method=="GET": return self.send_json({"response":folders})
            item=dict(id=10,ownerId=1,**body)
            folders.append(item)
            return self.send_json({"response":item})
        if path=="/api/v1/search":
            cursor=int(parse_qs(url.query).get("cursor",[10000])[0])
            batch=[rows[i] for i in sorted(rows,reverse=True) if i<cursor][:3]
            return self.send_json({"data":{"links":batch,"nextCursor":batch[-1]["id"] if len(batch)==3 else None},"success":True})
        if path.startswith("/api/v1/links"):
            if method=="DELETE":
                del rows[int(path.split("/")[-1])]
                return self.send_json({"response":"Deleted"})
            if method=="GET":
                return self.send_json({"response":dict(rows[int(path.split("/")[-1])],textContent="A synthetic archived excerpt.")})
            i=body.get("id",max(rows)+1)
            if method=="PUT":
                assert i==int(path.split("/")[-1]) and body["collection"]["ownerId"]==1
            assert "pinnedBy" not in body
            row=dict(rows.get(i,{})); row.update(body,id=i,collection=next(f for f in folders if f["id"]==body.get("collection",{}).get("id",1)),type="url")
            rows[i]=row
            return self.send_json({"response":row})
        if path=="/v1/models":
            return self.send_json({"data":[{"id":"test-model"},{"id":"local-embedding"}]})
        if path=="/v1/embeddings":
            assert body["model"]=="local-embedding"
            data=[{"index":i,"embedding":[1,0] if any(term in t.lower() for term in ("living room","television")) else [0,1]} for i,t in enumerate(body["input"])]
            return self.send_json({"data":list(reversed(data))})
        if path=="/v1/chat/completions":
            assert body["model"]=="test-model"
            metadata=json.loads(body["messages"][-1]["content"])
            if isinstance(metadata,list):
                quote=metadata[-1]["text"]
                points=[{"summary":"A fabricated citation.","passage":999,"quote":"unrelated"},
                        {"summary":"Keep viewing habits private.","passage":metadata[-1]["passage"],"quote":quote}]
                return self.send_json({"choices":[{"message":{"content":json.dumps({"points":points})}}]})
            assert metadata["page_excerpt"] in ("","A synthetic archived excerpt.")
            assert "test-token" not in str(body)
            answer={"description":"A reviewed description.","tags":["Native Qt"],"collection":"Field notes"}
            return self.send_json({"choices":[{"message":{"content":json.dumps(answer)}}]})
        self.send_json({"response":"Unknown route"},404)
    do_GET=do_POST=do_PUT=do_DELETE=route

server=HTTPServer(("127.0.0.1",0),Handler)
import pathlib, ssl, subprocess, sys
root = pathlib.Path(sys.argv[1])
key, cert = root / "tls.key", root / "tls.crt"
subprocess.run(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-noenc", "-days", "1",
                "-subj", "/CN=localhost", "-addext", "subjectAltName=IP:127.0.0.1",
                "-keyout", key, "-out", cert], check=True, stderr=subprocess.DEVNULL)
tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
tls.load_cert_chain(cert, key)
server.socket = tls.wrap_socket(server.socket, server_side=True)
print(server.server_port,flush=True)
server.serve_forever()
