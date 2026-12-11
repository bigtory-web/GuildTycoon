// Tiny static server for the web build: node build/serve.js  (http://localhost:8060, https on 8443 for phones)
const http = require("http"), https = require("https"), fs = require("fs"), path = require("path");
const root = path.join(__dirname, "web");
const types = {".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png"};
function handle(req, res) {
  const p = path.join(root, decodeURIComponent(req.url.split("?")[0]) === "/" ? "index.html" : decodeURIComponent(req.url.split("?")[0]));
  if (!p.startsWith(root)) { res.writeHead(403); return res.end(); }
  fs.readFile(p, (err, data) => {
    if (err) { res.writeHead(404); return res.end(); }
    res.writeHead(200, {"Content-Type": types[path.extname(p)] || "application/octet-stream"});
    res.end(data);
  });
}
http.createServer(handle).listen(8060, "0.0.0.0", () => console.log("serving on 8060"));
// Godot web needs a secure context (AudioWorklet), so phones over a non-localhost address use https with a self-signed cert
const cert = path.join(__dirname, "cert");
if (fs.existsSync(path.join(cert, "key.pem")))
  https.createServer({key: fs.readFileSync(path.join(cert, "key.pem")), cert: fs.readFileSync(path.join(cert, "cert.pem"))}, handle)
    .listen(8443, "0.0.0.0", () => console.log("https on 8443"));
