package com.readeros.simple;

import android.util.Log;
import java.io.BufferedInputStream;
import java.io.BufferedOutputStream;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.Inet4Address;
import java.net.InetAddress;
import java.net.NetworkInterface;
import java.net.ServerSocket;
import java.net.Socket;
import java.net.SocketTimeoutException;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.security.SecureRandom;
import java.util.Enumeration;
import java.util.Locale;
import java.util.UUID;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/** Explicit, time-limited receiver for trusted local Wi-Fi networks. */
final class SendBooksServer {
    private static final int PORT = 8765;
    private static final long MAX_UPLOAD = 50L * 1024 * 1024;
    private static final long SESSION_MS = 15L * 60 * 1000;
    private final ServerSocket listener;
    private final File booksDir;
    interface UploadListener { void onImported(String name); }
    private final UploadListener onImported;
    private final String code;
    private final long expiresAt;
    private volatile Socket activeSocket;
    private volatile boolean running = true;
    private volatile int imports = 0;

    private SendBooksServer(File dir, UploadListener onImported) throws IOException {
        booksDir = dir;
        this.onImported = onImported;
        if (!booksDir.isDirectory() && !booksDir.mkdirs()) {
            throw new IOException("Cannot create Books directory");
        }
        InetAddress wifi = wifiAddress();
        if (wifi == null) throw new IOException("Connect to Wi-Fi before receiving books");
        code = newCode();
        expiresAt = System.currentTimeMillis() + SESSION_MS;
        listener = new ServerSocket(PORT, 4, wifi);
        listener.setSoTimeout(1200);
        Thread thread = new Thread(this::serve, "ReaderOS-SendBooks");
        thread.setDaemon(true);
        thread.start();
    }

    static SendBooksServer start(File directory, UploadListener onImported)
            throws IOException {
        return new SendBooksServer(directory, onImported);
    }

    String code() { return code; }
    String address() { return listener.getInetAddress().getHostAddress(); }

    static String newCode() {
        byte[] random = new byte[12];
        new SecureRandom().nextBytes(random);
        StringBuilder value = new StringBuilder();
        for (byte b : random) value.append(String.format(Locale.ROOT, "%02x", b & 0xff));
        return value.toString();
    }

    long remainingSeconds() {
        return Math.max(0L, (expiresAt - System.currentTimeMillis() + 999L) / 1000L);
    }

    int importedCount() { return imports; }

    boolean isRunning() {
        return running && !listener.isClosed()
            && System.currentTimeMillis() < expiresAt;
    }

    void stop() {
        running = false;
        try { listener.close(); } catch (IOException ignored) { }
        Socket socket = activeSocket;
        if (socket != null) try { socket.close(); } catch (IOException ignored) { }
    }

    static String localAddress() {
        InetAddress wifi = wifiAddress();
        return wifi == null ? "DEVICE-IP" : wifi.getHostAddress();
    }

    private static InetAddress wifiAddress() {
        try {
            Enumeration<NetworkInterface> nets = NetworkInterface.getNetworkInterfaces();
            while (nets.hasMoreElements()) {
                NetworkInterface net = nets.nextElement();
                if (!net.isUp() || net.isLoopback()) continue;
                Enumeration<InetAddress> addresses = net.getInetAddresses();
                while (addresses.hasMoreElements()) {
                    InetAddress addr = addresses.nextElement();
                    if (!(addr instanceof Inet4Address) || addr.isLoopbackAddress()) continue;
                    String name = net.getName().toLowerCase(Locale.ROOT);
                    if (name.startsWith("wlan") || name.startsWith("wifi"))
                        return addr;
                }
            }
            return null;
        } catch (Exception e) {
            return null;
        }
    }

    private void serve() {
        while (isRunning()) {
            try (Socket socket = listener.accept()) {
                activeSocket = socket;
                if (!isRunning()) continue;
                socket.setSoTimeout(20000);
                handle(socket);
            } catch (SocketTimeoutException ignored) {
                // Wake periodically to enforce session expiry.
            } catch (IOException e) {
                if (running) Log.w("ReaderOS", "Send Books request failed", e);
            } catch (Exception e) {
                Log.w("ReaderOS", "Send Books rejected request", e);
            } finally {
                activeSocket = null;
            }
        }
        stop();
    }

    private void handle(Socket socket) throws IOException {
        InputStream in = new BufferedInputStream(socket.getInputStream());
        OutputStream out = new BufferedOutputStream(socket.getOutputStream());
        byte[] headers = readHeaders(in, expiresAt);
        if (headers == null) {
            respond(out, 400, "text/plain", "Invalid request");
            return;
        }
        String head = new String(headers, StandardCharsets.ISO_8859_1);
        String[] lines = head.split("\\r\\n");
        if (lines.length == 0) {
            respond(out, 400, "text/plain", "Invalid request");
            return;
        }
        String[] request = lines[0].split(" ");
        if (request.length != 3 || !request[2].startsWith("HTTP/1.")) {
            respond(out, 400, "text/plain", "Invalid request");
            return;
        }
        String method = request[0];
        String target = request[1];
        String path = target.split("\\?", 2)[0];
        String suppliedCode = parameter(target, "code");
        if (suppliedCode == null || !constantEqual(code, suppliedCode)) {
            respond(out, 403, "text/plain", "Invalid or expired transfer link");
            return;
        }
        if (!isRunning()) {
            respond(out, 410, "text/plain", "Transfer session expired");
            return;
        }
        if ("GET".equals(method) && "/".equals(path)) {
            respond(out, 200, "text/html; charset=utf-8", uploadPage(code));
        } else if ("GET".equals(method) && "/status".equals(path)) {
            respond(out, 200, "application/json; charset=utf-8",
                "{\"remainingSeconds\":" + remainingSeconds()
                + ",\"imported\":" + importedCount() + "}");
        } else if ("POST".equals(method) && "/upload".equals(path)) {
            long length;
            try { length = uploadLength(lines); }
            catch (IOException error) {
                int status = error.getMessage().startsWith("File must") ? 413 : 400;
                respond(out, status, "text/plain", error.getMessage());
                return;
            }
            String fileName = parameter(target, "name");
            String result;
            try {
                result = receiveBook(booksDir, in, fileName, length, expiresAt);
            } catch (IOException e) {
                respond(out, 400, "text/plain", "Upload rejected: " + e.getMessage());
                return;
            }
            imports++;
            if (onImported != null) onImported.onImported(result);
            respond(out, 200, "text/plain; charset=utf-8", "Imported: " + result);
        } else {
            respond(out, 404, "text/plain", "Not found");
        }
    }

    private static boolean constantEqual(String a, String b) {
        return java.security.MessageDigest.isEqual(
            a.getBytes(StandardCharsets.UTF_8), b.getBytes(StandardCharsets.UTF_8));
    }

    static long uploadLength(String[] lines) throws IOException {
        long length = -1;
        boolean seenLength = false;
        for (String line : lines) {
            String lower = line.toLowerCase(Locale.ROOT);
            if (lower.startsWith("transfer-encoding:"))
                throw new IOException("Unsupported transfer encoding");
            if (lower.startsWith("content-length:")) {
                if (seenLength) throw new IOException("Duplicate content length");
                seenLength = true;
                try { length = Long.parseLong(line.split(":", 2)[1].trim()); }
                catch (NumberFormatException e) { throw new IOException("Invalid content length"); }
            }
        }
        if (length < 1 || length > MAX_UPLOAD) throw new IOException("File must be 1 byte to 50 MB");
        return length;
    }

    private static String parameter(String target, String name) {
        int index = target.indexOf('?');
        if (index < 0) return null;
        for (String pair : target.substring(index + 1).split("&")) {
            String[] parts = pair.split("=", 2);
            if (parts.length == 2 && name.equals(parts[0])) {
                try { return URLDecoder.decode(parts[1], "UTF-8"); }
                catch (Exception ignored) { return null; }
            }
        }
        return null;
    }

    private static byte[] readHeaders(InputStream in, long deadline) throws IOException {
        ByteArrayOutputStream buffer = new ByteArrayOutputStream();
        int state = 0;
        while (buffer.size() < 16384) {
            if (System.currentTimeMillis() >= deadline) throw new IOException("Transfer session expired");
            int b = in.read();
            if (b < 0) return null;
            buffer.write(b);
            if (state == 0) state = (b == '\r') ? 1 : 0;
            else if (state == 1) state = (b == '\n') ? 2 : 0;
            else if (state == 2) state = (b == '\r') ? 3 : 0;
            else if (state == 3) {
                if (b == '\n') return buffer.toByteArray();
                state = 0;
            }
        }
        return null;
    }

    static String receiveBook(File booksDir, InputStream in, String requestedName, long length)
            throws IOException {
        return receiveBook(booksDir, in, requestedName, length, Long.MAX_VALUE);
    }

    static String receiveBook(File booksDir, InputStream in, String requestedName, long length,
            long deadline)
            throws IOException {
        if (length < 1 || length > MAX_UPLOAD) throw new IOException("File must be 1 byte to 50 MB");
        if (requestedName == null) throw new IOException("Missing filename");
        String name = requestedName.replace('\\', '/');
        name = name.substring(name.lastIndexOf('/') + 1);
        name = name.replaceAll("[^A-Za-z0-9._ -]", "_");
        if (name.length() > 100 || name.startsWith(".") || name.trim().isEmpty())
            throw new IOException("Invalid filename");
        String lower = name.toLowerCase(Locale.ROOT);
        if (!lower.endsWith(".epub") && !lower.endsWith(".pdf"))
            throw new IOException("Only EPUB and PDF files are supported");
        File temp = new File(booksDir, ".readeros-upload-" + UUID.randomUUID() + ".tmp");
        try {
            try (OutputStream file = new FileOutputStream(temp)) {
                byte[] buffer = new byte[16384];
                long remaining = length;
                while (remaining > 0) {
                    if (System.currentTimeMillis() >= deadline)
                        throw new IOException("Transfer session expired");
                    int n = in.read(buffer, 0, (int) Math.min(buffer.length, remaining));
                    if (n < 0) throw new IOException("Incomplete upload");
                    file.write(buffer, 0, n);
                    remaining -= n;
                }
            }
            if (System.currentTimeMillis() >= deadline)
                throw new IOException("Transfer session expired");
            if (!validBook(temp, lower.endsWith(".pdf")))
                throw new IOException("File content does not match EPUB/PDF format");
            if (System.currentTimeMillis() >= deadline)
                throw new IOException("Transfer session expired");
            int dot = name.lastIndexOf('.');
            String base = name.substring(0, dot);
            String ext = name.substring(dot);
            File destination = new File(booksDir, name);
            for (int suffix = 2; destination.exists() && suffix <= 999; suffix++)
                destination = new File(booksDir, base + " (" + suffix + ")" + ext);
            if (destination.exists()) throw new IOException("Too many duplicates");
            Files.move(temp.toPath(), destination.toPath());
            return destination.getName();
        } finally {
            if (temp.exists()) temp.delete();
        }
    }

    private static boolean validBook(File file, boolean pdf) {
        try {
            if (pdf) {
                byte[] bytes = new byte[5];
                try (InputStream input = new FileInputStream(file)) {
                    return input.read(bytes) == 5
                        && "%PDF-".equals(new String(bytes, StandardCharsets.US_ASCII));
                }
            }
            try (ZipFile zip = new ZipFile(file)) {
                ZipEntry mimetype = zip.getEntry("mimetype");
                ZipEntry container = zip.getEntry("META-INF/container.xml");
                if (mimetype == null || container == null) return false;
                byte[] bytes = new byte["application/epub+zip".length() + 1];
                try (InputStream input = zip.getInputStream(mimetype)) {
                    int count = 0;
                    while (count < bytes.length) {
                        int n = input.read(bytes, count, bytes.length - count);
                        if (n < 0) break;
                        count += n;
                    }
                    return count == "application/epub+zip".length()
                        && "application/epub+zip".equals(
                            new String(bytes, 0, count, StandardCharsets.US_ASCII));
                }
            }
        } catch (Exception e) {
            return false;
        }
    }

    private static void respond(OutputStream output, int status, String mime, String body)
            throws IOException {
        String reason = status == 200 ? "OK" : status == 403 ? "Forbidden"
            : status == 413 ? "Payload Too Large" : "Error";
        byte[] payload = body.getBytes(StandardCharsets.UTF_8);
        String headers = "HTTP/1.1 " + status + " " + reason + "\r\n"
            + "Content-Type: " + mime + "\r\n"
            + "Content-Length: " + payload.length + "\r\n"
            + "Cache-Control: no-store\r\n"
            + "Referrer-Policy: no-referrer\r\n"
            + "X-Content-Type-Options: nosniff\r\n"
            + "Connection: close\r\n\r\n";
        output.write(headers.getBytes(StandardCharsets.US_ASCII));
        output.write(payload);
        output.flush();
    }

    private static String uploadPage(String code) {
        return
            "<!doctype html>\n" +
            "<html lang=\"en\"><head><meta charset=\"utf-8\">\n" +
            "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\n" +
            "<title>Send to ReaderOS</title>\n" +
            "<style>\n" +
            ":root{color-scheme:light}*{box-sizing:border-box}\n" +
            "body{font:16px system-ui,-apple-system,sans-serif;margin:0 auto;max-width:570px;padding:24px 18px;background:#f3f0e8;color:#303b35}\n" +
            "h1{font-size:1.75rem;letter-spacing:-.04em;margin-bottom:4px}h2{font-size:1.1rem}\n" +
            "p{line-height:1.5}.muted{color:#59665e}.panel{background:#fff;border:1px solid #dedfd7;border-radius:14px;padding:16px;margin:20px 0}\n" +
            "#drop{border:2px dashed #83948a;border-radius:12px;text-align:center;padding:20px 10px}\n" +
            "#drop.active{background:#eef5ef;border-color:#325d44}input[type=file]{width:100%;max-width:100%;margin-top:10px}\n" +
            "button{font:inherit;padding:12px 20px;background:#303b35;color:#fff;border:0;border-radius:8px;cursor:pointer;min-height:46px}\n" +
            "button:disabled{opacity:.5;cursor:not-allowed}progress{width:100%;height:14px;accent-color:#38694d}\n" +
            "li{margin:8px 0;overflow-wrap:anywhere}#status{font-weight:600}#session{font-size:14px}\n" +
            "</style></head><body>\n" +
            "<h1>Send to ReaderOS</h1>\n" +
            "<p class=\"muted\">Choose EPUB or PDF books on this device. Open them from KOReader's File Browser in /Books.</p>\n" +
            "<div class=\"panel\"><p id=\"session\" aria-live=\"polite\">Checking receiver...</p>\n" +
            "<div id=\"drop\"><strong>Select books or drop them here</strong>\n" +
            "<input id=\"files\" type=\"file\" multiple accept=\".epub,.pdf,application/pdf,application/epub+zip\"></div>\n" +
            "<p id=\"selected\" class=\"muted\">No books selected.</p>\n" +
            "<button id=\"send\">Send books</button>\n" +
            "<p id=\"status\" role=\"status\" aria-live=\"polite\">Ready when you are.</p>\n" +
            "<progress id=\"progress\" max=\"100\" value=\"0\"></progress>\n" +
            "<ol id=\"results\" aria-label=\"Individual transfer results\"></ol></div>\n" +
            "<p class=\"muted\">Books remain on your tablet. The temporary link works only while the receiver is active on a trusted local network. Maximum 50 MB per file.</p>\n" +
            "<script>\n" +
            "const token=new URL(location.href).searchParams.get('code')||'';\n" +
            "const fileInput=document.getElementById('files');\n" +
            "const drop=document.getElementById('drop');\n" +
            "const selected=document.getElementById('selected');\n" +
            "const status=document.getElementById('status');\n" +
            "const session=document.getElementById('session');\n" +
            "const progress=document.getElementById('progress');\n" +
            "const send=document.getElementById('send');\n" +
            "const results=document.getElementById('results');\n" +
            "let chosen=[];let active=false;\n" +
            "function describe(){selected.textContent=chosen.length?chosen.length+' book(s) selected: '+chosen.map(f=>f.name).join(', '):'No books selected.'}\n" +
            "fileInput.addEventListener('change',()=>{chosen=Array.from(fileInput.files);describe()});\n" +
            "drop.addEventListener('dragover',e=>{e.preventDefault();drop.classList.add('active')});\n" +
            "drop.addEventListener('dragleave',()=>drop.classList.remove('active'));\n" +
            "drop.addEventListener('drop',e=>{e.preventDefault();drop.classList.remove('active');chosen=Array.from(e.dataTransfer.files);describe()});\n" +
            "function result(message){const li=document.createElement('li');li.textContent=message;results.appendChild(li)}\n" +
            "async function checkSession(){\n" +
            " if(active)return;\n" +
            " if(!token){session.textContent='Missing transfer pairing code.';send.disabled=true;return}\n" +
            " try{\n" +
            "  const response=await fetch('/status?code='+encodeURIComponent(token),{cache:'no-store'});\n" +
            "  if(!response.ok)throw Error('Session unavailable');\n" +
            "  const data=await response.json();\n" +
            "  session.textContent='Receiver active | '+Math.ceil(data.remainingSeconds/60)+' min left | '+data.imported+' imported this session';\n" +
            "  send.disabled=false;\n" +
            " }catch(e){session.textContent='Receiver unavailable or link expired. Start Send Books again on your tablet.';send.disabled=true}\n" +
            "}\n" +
            "async function sendFiles(){\n" +
            " if(!chosen.length){status.textContent='Select at least one EPUB or PDF.';return}\n" +
            " if(!token){status.textContent='Missing pairing code.';return}\n" +
            " active=true;send.disabled=true;results.replaceChildren();progress.value=0;\n" +
            " let ok=0;let attempted=0;\n" +
            " for(let i=0;i<chosen.length;i++){\n" +
            "  const file=chosen[i];\n" +
            "  if(!/\\.(epub|pdf)$/i.test(file.name)||file.size<1||file.size>50*1024*1024){\n" +
            "   result(file.name+': only nonempty EPUB/PDF files up to 50 MB');continue;\n" +
            "  }\n" +
            "  attempted++;\n" +
            "  status.textContent='Sending '+(i+1)+' of '+chosen.length+': '+file.name;\n" +
            "  progress.value=0;\n" +
            "  const success=await new Promise(done=>{\n" +
            "   const xhr=new XMLHttpRequest();\n" +
            "   xhr.open('POST','/upload?code='+encodeURIComponent(token)+'&name='+encodeURIComponent(file.name));\n" +
            "   xhr.timeout=90000;\n" +
            "   xhr.upload.onprogress=e=>{if(e.lengthComputable)progress.value=Math.round(e.loaded*100/e.total)};\n" +
            "   xhr.onload=()=>{const good=xhr.status===200;result(file.name+': '+(xhr.responseText||'HTTP '+xhr.status));done(good)};\n" +
            "   xhr.onerror=()=>{result(file.name+': network error');done(false)};\n" +
            "   xhr.ontimeout=()=>{result(file.name+': upload timed out');done(false)};\n" +
            "   xhr.send(file);\n" +
            "  });\n" +
            "  if(success)ok++;\n" +
            " }\n" +
            " status.textContent=ok+' of '+attempted+' compatible books transferred.';\n" +
            " active=false;await checkSession();\n" +
            "}\n" +
            "send.addEventListener('click',sendFiles);\n" +
            "setInterval(checkSession,5000);checkSession();\n" +
            "</script></body></html>\n";
    }
}
