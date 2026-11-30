package com.readeros.simple;

import java.nio.charset.StandardCharsets;
import java.util.Arrays;

/**
 * Small, offline QR encoder for ReaderOS transfer URLs.
 * Fixed QR version 5, error correction L, byte mode, mask pattern 0.
 * Suitable for local IPv4 URLs with a short, temporary pairing token.
 */
final class QrCodeV5 {
    private static final int SIZE = 37;
    private static final int DATA_CODEWORDS = 108;
    private static final int ECC_CODEWORDS = 26;

    private QrCodeV5() { }

    static boolean[][] encode(String text) {
        byte[] message = text.getBytes(StandardCharsets.UTF_8);
        if (message.length > 106) {
            throw new IllegalArgumentException("Transfer URL too long for QR code");
        }
        byte[] data = encodeData(message);
        byte[] ecc = eccRemainder(data, eccDivisor(ECC_CODEWORDS));
        byte[] all = Arrays.copyOf(data, data.length + ecc.length);
        System.arraycopy(ecc, 0, all, data.length, ecc.length);

        boolean[][] modules = new boolean[SIZE][SIZE];
        boolean[][] fixed = new boolean[SIZE][SIZE];
        for (int[] pos : new int[][] {{3, 3}, {SIZE - 4, 3}, {3, SIZE - 4}})
            finder(modules, fixed, pos[0], pos[1]);
        for (int i = 8; i < SIZE - 8; i++) {
            function(modules, fixed, i, 6, (i & 1) == 0);
            function(modules, fixed, 6, i, (i & 1) == 0);
        }
        alignment(modules, fixed, SIZE - 7, SIZE - 7);
        format(modules, fixed);

        int bitIndex = 0;
        boolean upward = true;
        for (int right = SIZE - 1; right >= 1; right -= 2) {
            if (right == 6) right = 5;
            for (int vert = 0; vert < SIZE; vert++) {
                int y = upward ? SIZE - 1 - vert : vert;
                for (int dx = 0; dx < 2; dx++) {
                    int x = right - dx;
                    if (fixed[y][x]) continue;
                    boolean dark = bitIndex < all.length * 8
                        && ((all[bitIndex >>> 3] >>> (7 - (bitIndex & 7))) & 1) != 0;
                    bitIndex++;
                    // QR mask 0.
                    modules[y][x] = dark ^ ((x + y) % 2 == 0);
                }
            }
            upward = !upward;
        }
        if (bitIndex < all.length * 8)
            throw new IllegalStateException("Insufficient QR matrix capacity");
        return modules;
    }

    private static byte[] encodeData(byte[] message) {
        byte[] result = new byte[DATA_CODEWORDS];
        int bit = 0;
        bit = appendBits(result, bit, 0x4, 4); // byte mode
        bit = appendBits(result, bit, message.length, 8);
        for (byte b : message) bit = appendBits(result, bit, b & 255, 8);
        bit += Math.min(4, result.length * 8 - bit); // terminator zeros
        bit += (8 - bit % 8) % 8; // pad to byte boundary
        boolean toggle = false;
        while (bit < result.length * 8) {
            bit = appendBits(result, bit, toggle ? 0x11 : 0xEC, 8);
            toggle = !toggle;
        }
        return result;
    }

    private static int appendBits(byte[] result, int offset, int value, int count) {
        if (offset + count > result.length * 8)
            throw new IllegalArgumentException("QR payload too long");
        for (int i = count - 1; i >= 0; i--, offset++) {
            if (((value >>> i) & 1) != 0)
                result[offset >>> 3] |= (byte) (1 << (7 - (offset & 7)));
        }
        return offset;
    }

    private static int multiply(int x, int y) {
        int z = 0;
        for (int i = 7; i >= 0; i--) {
            z = (z << 1) ^ ((z >>> 7) * 0x11D);
            z ^= ((y >>> i) & 1) * x;
        }
        return z & 255;
    }

    private static byte[] eccDivisor(int degree) {
        byte[] result = new byte[degree];
        result[degree - 1] = 1;
        int root = 1;
        for (int i = 0; i < degree; i++) {
            for (int j = 0; j < degree; j++) {
                result[j] = (byte) multiply(result[j] & 255, root);
                if (j + 1 < degree) result[j] ^= result[j + 1];
            }
            root = multiply(root, 2);
        }
        return result;
    }

    private static byte[] eccRemainder(byte[] data, byte[] divisor) {
        byte[] result = new byte[divisor.length];
        for (byte b : data) {
            int factor = (b ^ result[0]) & 255;
            System.arraycopy(result, 1, result, 0, result.length - 1);
            result[result.length - 1] = 0;
            for (int i = 0; i < result.length; i++)
                result[i] ^= (byte) multiply(divisor[i] & 255, factor);
        }
        return result;
    }

    private static void function(boolean[][] modules, boolean[][] fixed,
            int x, int y, boolean dark) {
        modules[y][x] = dark;
        fixed[y][x] = true;
    }

    private static void finder(boolean[][] modules, boolean[][] fixed, int cx, int cy) {
        for (int dy = -4; dy <= 4; dy++) {
            for (int dx = -4; dx <= 4; dx++) {
                int x = cx + dx, y = cy + dy;
                if (x < 0 || x >= SIZE || y < 0 || y >= SIZE) continue;
                int distance = Math.max(Math.abs(dx), Math.abs(dy));
                function(modules, fixed, x, y, distance != 2 && distance != 4);
            }
        }
    }

    private static void alignment(boolean[][] modules, boolean[][] fixed, int cx, int cy) {
        for (int dy = -2; dy <= 2; dy++) {
            for (int dx = -2; dx <= 2; dx++) {
                int distance = Math.max(Math.abs(dx), Math.abs(dy));
                function(modules, fixed, cx + dx, cy + dy, distance != 1);
            }
        }
    }

    private static void format(boolean[][] modules, boolean[][] fixed) {
        // Format information for ECC level L and mask pattern 0 (including BCH and XOR mask).
        int bits = 0x77C4;
        for (int i = 0; i <= 5; i++)
            function(modules, fixed, 8, i, ((bits >>> i) & 1) != 0);
        function(modules, fixed, 8, 7, ((bits >>> 6) & 1) != 0);
        function(modules, fixed, 8, 8, ((bits >>> 7) & 1) != 0);
        function(modules, fixed, 7, 8, ((bits >>> 8) & 1) != 0);
        for (int i = 9; i < 15; i++)
            function(modules, fixed, 14 - i, 8, ((bits >>> i) & 1) != 0);
        for (int i = 0; i < 8; i++)
            function(modules, fixed, SIZE - 1 - i, 8, ((bits >>> i) & 1) != 0);
        for (int i = 8; i < 15; i++)
            function(modules, fixed, 8, SIZE - 15 + i, ((bits >>> i) & 1) != 0);
        function(modules, fixed, 8, SIZE - 8, true);
    }
}
