package com.readeros.simple;

import com.google.zxing.qrcode.decoder.Decoder;
import com.google.zxing.common.BitMatrix;

public final class QrSmoke {
    public static void main(String[] args) throws Exception {
        String url = "http://192.168.100.123:8765/?code=0123456789abcdef01234567";
        boolean[][] qr = QrCodeV5.encode(url);
        BitMatrix matrix = new BitMatrix(qr.length);
        for (int y = 0; y < qr.length; y++) for (int x = 0; x < qr.length; x++)
            if (qr[y][x]) matrix.set(x, y);
        String decoded = new Decoder().decode(matrix).getText();
        if (!url.equals(decoded)) throw new AssertionError("QR URL mismatch: " + decoded);
        System.out.println("QR checks: PASS (encoded transfer URL decodes exactly)");
    }
}
