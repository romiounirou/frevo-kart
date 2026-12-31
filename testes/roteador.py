"""O lado de um roteador que atende pedidos de porta (UPnP), para as casas de mentira de testes/internet.py. Roda num aparelho da casa com o endereço .1.
Responde à busca, descreve-se, conta o endereço de fora e obedece a quem pede para abrir ou fechar uma porta. O que faz sai na tela, uma linha por pedido, e
quem mexe no NAT de verdade é testes/internet.py, que está lendo. Uma linha com um endereço, na entrada, é a operadora trocando o de fora: o roteador esquece as portas.

    python3 testes/roteador.py 192.168.1.1 203.0.112.2 [recusa]
"""
import sys, re, socket, struct, threading, http.server
EU, FORA = sys.argv[1:3]; RECUSA = "recusa" in sys.argv; TIPO = "urn:schemas-upnp-org:service:WANIPConnection:1"; ABERTAS = {}
DESC = f"""<?xml version="1.0"?>
<root xmlns="urn:schemas-upnp-org:device-1-0"><specVersion><major>1</major><minor>0</minor></specVersion><URLBase>http://{EU}:5000/</URLBase>
<device><deviceType>urn:schemas-upnp-org:device:InternetGatewayDevice:1</deviceType><friendlyName>Roteador de mentira</friendlyName><manufacturer>Teste</manufacturer><modelName>Teste</modelName><UDN>uuid:0000-1</UDN>
<deviceList><device><deviceType>urn:schemas-upnp-org:device:WANDevice:1</deviceType><friendlyName>WAN</friendlyName><manufacturer>Teste</manufacturer><modelName>Teste</modelName><UDN>uuid:0000-2</UDN>
<serviceList><service><serviceType>urn:schemas-upnp-org:service:WANCommonInterfaceConfig:1</serviceType><serviceId>urn:upnp-org:serviceId:WANCommonIFC1</serviceId><controlURL>/ctl/c</controlURL><eventSubURL>/evt/c</eventSubURL><SCPDURL>/c.xml</SCPDURL></service></serviceList>
<deviceList><device><deviceType>urn:schemas-upnp-org:device:WANConnectionDevice:1</deviceType><friendlyName>WANC</friendlyName><manufacturer>Teste</manufacturer><modelName>Teste</modelName><UDN>uuid:0000-3</UDN>
<serviceList><service><serviceType>{TIPO}</serviceType><serviceId>urn:upnp-org:serviceId:WANIPConn1</serviceId><controlURL>/ctl/i</controlURL><eventSubURL>/evt/i</eventSubURL><SCPDURL>/i.xml</SCPDURL></service></serviceList>
</device></deviceList></device></deviceList></device></root>""".encode()
class Web(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(s, *a): pass
    def manda(s, n, b): s.send_response(n); s.send_header("Content-Type", 'text/xml; charset="utf-8"'); s.send_header("Content-Length", str(len(b))); s.send_header("Connection", "close"); s.end_headers(); s.wfile.write(b); s.close_connection = True
    def do_GET(s): s.manda(200, DESC) if s.path == "/desc.xml" else s.manda(404, b"")
    def do_POST(s):
        x = s.rfile.read(int(s.headers.get("Content-Length", 0))).decode("utf8", "replace"); ac = s.headers.get("SOAPAction", "").strip('"').split("#")[-1]; v = lambda c: (re.search(f"<{c}[^>]*>([^<]*)</{c}>", x) or [None, ""])[1]
        def ok(c=""): s.manda(200, f'<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/"><s:Body><u:{ac}Response xmlns:u="{TIPO}">{c}</u:{ac}Response></s:Body></s:Envelope>'.encode())
        def nao(n, m): s.manda(500, f'<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><s:Fault><faultcode>s:Client</faultcode><faultstring>UPnPError</faultstring><detail><UPnPError xmlns="urn:schemas-upnp-org:control-1-0"><errorCode>{n}</errorCode><errorDescription>{m}</errorDescription></UPnPError></detail></s:Fault></s:Body></s:Envelope>'.encode())
        if ac == "GetStatusInfo": ok("<NewConnectionStatus>Connected</NewConnectionStatus><NewLastConnectionError>ERROR_NONE</NewLastConnectionError><NewUptime>999</NewUptime>")
        elif ac == "GetExternalIPAddress": ok(f"<NewExternalIPAddress>{FORA}</NewExternalIPAddress>")
        elif ac == "AddPortMapping":
            k = (v("NewProtocol"), int(v("NewExternalPort") or 0)); d = (v("NewInternalClient"), int(v("NewInternalPort") or 0))
            if RECUSA: print("recusou", *k, flush=True); return nao(718, "ConflictInMappingEntry")
            if d[0] != s.client_address[0]: return nao(606, "Action not authorized")      # como os roteadores de verdade: cada um só pede porta para si
            if ABERTAS.get(k, d) != d: return nao(718, "ConflictInMappingEntry")
            ABERTAS[k] = d; print("abre", *k, *d, "por", v("NewLeaseDuration"), v("NewPortMappingDescription").replace(" ", "_"), flush=True); ok()
        elif ac == "DeletePortMapping":
            k = (v("NewProtocol"), int(v("NewExternalPort") or 0))
            if k in ABERTAS: ABERTAS.pop(k); print("fecha", *k, flush=True); ok()
            else: nao(714, "NoSuchEntryInArray")
        else: nao(401, "Invalid Action")
def busca():
    u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); u.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); u.bind(("", 1900)); u.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, struct.pack("4s4s", socket.inet_aton("239.255.255.250"), socket.inet_aton(EU)))
    print("no ar", flush=True)
    while True:
        b, d = u.recvfrom(2000); t = b.decode("latin1"); m = re.search(r"(?im)^ST:\s*(\S+)", t)
        if not t.startswith("M-SEARCH") or not m: continue
        st = m[1]
        if st in ("ssdp:all", "upnp:rootdevice") or "InternetGatewayDevice" in st or "WANIPConnection:1" in st: u.sendto(f"HTTP/1.1 200 OK\r\nCACHE-CONTROL: max-age=120\r\nST: {st}\r\nUSN: uuid:0000-1::{st}\r\nEXT:\r\nSERVER: Teste/1 UPnP/1.1 Teste/1\r\nLOCATION: http://{EU}:5000/desc.xml\r\n\r\n".encode(), d)
class Porta(http.server.ThreadingHTTPServer):
    def server_bind(s): s.socket.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.socket.bind(s.server_address); s.server_name, s.server_port = s.server_address      # o de sempre pergunta o próprio nome ao DNS, que aqui não existe, e fica esperando
def operadora():
    global FORA
    for l in sys.stdin: ABERTAS.clear(); FORA = l.strip()
w = Porta((EU, 5000), Web); threading.Thread(target=busca, daemon=True).start(); threading.Thread(target=operadora, daemon=True).start(); w.serve_forever()
