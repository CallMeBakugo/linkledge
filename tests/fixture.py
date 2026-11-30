"""Disposable HTTP services for the native UI integration test."""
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
            if self.headers.get("Authorization")!="Bearer test-token":
                return self.send_json({"response":"Invalid token"},401)
        elif self.headers.get("Authorization")!="Bearer model-token":
            return self.send_json({"error":{"message":"Wrong model credentials"}},401)
        method=self.command
        body=json.loads(self.rfile.read(int(self.headers.get("Content-Length",0))) or b"{}")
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
            row=dict(body,id=i,collection=next(f for f in folders if f["id"]==body.get("collection",{}).get("id",1)),type="url")
            rows[i]=row
            return self.send_json({"response":row})
        if path=="/v1/models":
            return self.send_json({"data":[{"id":"test-model"}]})
        if path=="/v1/chat/completions":
            assert body["model"]=="test-model"
            metadata=json.loads(body["messages"][-1]["content"])
            assert metadata["page_excerpt"]=="A synthetic archived excerpt."
            assert "test-token" not in str(body)
            answer={"description":"A reviewed description.","tags":["Native Qt"],"collection":"Field notes"}
            return self.send_json({"choices":[{"message":{"content":json.dumps(answer)}}]})
        self.send_json({"response":"Unknown route"},404)
    do_GET=do_POST=do_PUT=do_DELETE=route

server=HTTPServer(("127.0.0.1",0),Handler)
print(server.server_port,flush=True)
server.serve_forever()
