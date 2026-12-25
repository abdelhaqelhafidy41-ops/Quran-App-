import java.io.*;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.file.*;

/** أداة مؤقتة لنقل الملفات الثنائية بين الهاتف والسحابة أثناء إصلاح معمارية armeabi-v7a. تُحذف بعد انتهاء الإصلاح.
 *  الإدخال القياسي: السطر1 = download أو upload، السطر2 = الرابط، السطر3 = مسار الملف على الهاتف. */
public class Fetcher {
    public static void main(String[] args) throws Exception {
        BufferedReader br = new BufferedReader(new InputStreamReader(System.in));
        String mode = br.readLine();
        String url = br.readLine();
        String path = br.readLine();
        if (mode != null) mode = mode.trim();
        if (url != null) url = url.trim();
        if (path != null) path = path.trim();
        if (mode == null || url == null || path == null) {
            System.out.println("FETCH_ERROR missing mode/url/path lines");
            return;
        }
        if ("upload".equals(mode)) {
            Path src = Paths.get(path);
            long size = Files.size(src);
            HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
            c.setConnectTimeout(30000);
            c.setReadTimeout(300000);
            c.setRequestMethod("POST");
            c.setDoOutput(true);
            c.setFixedLengthStreamingMode(size);
            try (InputStream in = Files.newInputStream(src); OutputStream os = c.getOutputStream()) {
                byte[] buf = new byte[65536];
                int n;
                while ((n = in.read(buf)) >= 0) os.write(buf, 0, n);
            }
            int code = c.getResponseCode();
            String resp = new String(c.getInputStream().readAllBytes());
            System.out.println("HTTP " + code + " " + resp);
            System.out.println("UPLOAD_OK " + size + " -> " + url);
            return;
        }
        // download
        HttpURLConnection c = (HttpURLConnection) new URL(url).openConnection();
        c.setConnectTimeout(30000);
        c.setReadTimeout(300000);
        c.setInstanceFollowRedirects(true);
        int code = c.getResponseCode();
        System.out.println("HTTP " + code);
        if (code != 200) { System.out.println("FETCH_ERROR bad status"); return; }
        Path out = Paths.get(path);
        if (out.getParent() != null) Files.createDirectories(out.getParent());
        try (InputStream in = c.getInputStream(); OutputStream os = Files.newOutputStream(out)) {
            byte[] buf = new byte[65536];
            int n;
            while ((n = in.read(buf)) >= 0) os.write(buf, 0, n);
        }
        System.out.println("FETCH_OK " + Files.size(out) + " -> " + path);
    }
}
