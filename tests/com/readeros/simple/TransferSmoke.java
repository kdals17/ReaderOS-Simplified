package com.readeros.simple;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

public final class TransferSmoke {
    private static void require(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }
    private static boolean rejected(File dir, String name, byte[] content) throws Exception {
        try {
            SendBooksServer.receiveBook(dir, new ByteArrayInputStream(content), name, content.length);
            return false;
        } catch (java.io.IOException expected) { return true; }
    }
    private static byte[] epub() throws Exception {
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        try (ZipOutputStream zip = new ZipOutputStream(bytes)) {
            zip.putNextEntry(new ZipEntry("mimetype"));
            zip.write("application/epub+zip".getBytes(StandardCharsets.US_ASCII));
            zip.closeEntry();
            zip.putNextEntry(new ZipEntry("META-INF/container.xml"));
            zip.write("<container/>".getBytes(StandardCharsets.US_ASCII));
            zip.closeEntry();
        }
        return bytes.toByteArray();
    }
    public static void main(String[] args) throws Exception {
        File books = Files.createTempDirectory("readeros-books-").toFile();
        byte[] pdf = "%PDF-1.4\nsmoke test\n".getBytes(StandardCharsets.US_ASCII);
        try {
            require(SendBooksServer.uploadLength(new String[] {"POST /upload HTTP/1.1", "Content-Length: 12"}) == 12,
                "valid content length rejected");
            boolean duplicateLength = false;
            try { SendBooksServer.uploadLength(new String[] {"Content-Length: 12", "Content-Length: 13"}); }
            catch (java.io.IOException expected) { duplicateLength = true; }
            require(duplicateLength, "duplicate content length accepted");
            boolean encoded = false;
            try { SendBooksServer.uploadLength(new String[] {"Content-Length: 12", "Transfer-Encoding: chunked"}); }
            catch (java.io.IOException expected) { encoded = true; }
            require(encoded, "transfer encoding accepted");
            java.util.Set<String> codes = new java.util.HashSet<>();
            for (int i = 0; i < 32; i++) {
                String code = SendBooksServer.newCode();
                require(code.matches("[0-9a-f]{24}") && codes.add(code), "transfer token invalid or repeated");
            }
            require("sample.pdf".equals(SendBooksServer.receiveBook(books,
                new ByteArrayInputStream(pdf), "sample.pdf", pdf.length)), "PDF import failed");
            require("sample (2).pdf".equals(SendBooksServer.receiveBook(books,
                new ByteArrayInputStream(pdf), "sample.pdf", pdf.length)), "duplicate was overwritten");
            require(new File(books, "sample.pdf").isFile(), "book missing");
            require(new File(books, "sample (2).pdf").isFile(), "duplicate missing");
            byte[] epub = epub();
            require("story.epub".equals(SendBooksServer.receiveBook(books,
                new ByteArrayInputStream(epub), "story.epub", epub.length)), "EPUB import failed");
            require("traversal.pdf".equals(SendBooksServer.receiveBook(books,
                new ByteArrayInputStream(pdf), "../../traversal.pdf", pdf.length)),
                "path was not confined to Books");
            require(rejected(books, "bad.pdf", "wrong".getBytes(StandardCharsets.US_ASCII)),
                "invalid PDF accepted");
            require(rejected(books, "bad.txt", pdf), "invalid extension accepted");
            require(rejected(books, "empty.pdf", new byte[0]), "empty content accepted");
            boolean oversized = false;
            try {
                SendBooksServer.receiveBook(books, new ByteArrayInputStream(pdf),
                    "large.pdf", 50L * 1024 * 1024 + 1);
            } catch (java.io.IOException expected) { oversized = true; }
            require(oversized, "oversized body accepted");
            boolean incomplete = false;
            try {
                SendBooksServer.receiveBook(books, new ByteArrayInputStream(pdf),
                    "short.pdf", pdf.length + 1);
            } catch (java.io.IOException expected) { incomplete = true; }
            require(incomplete, "incomplete body accepted");
            boolean expired = false;
            try {
                SendBooksServer.receiveBook(books, new ByteArrayInputStream(pdf),
                    "late.pdf", pdf.length, System.currentTimeMillis() - 1);
            } catch (java.io.IOException expected) { expired = true; }
            require(expired, "expired transfer accepted");
            require(books.listFiles().length == 4, "rejected upload left a file");
            System.out.println("Transfer checks: PASS (headers, PDF, EPUB, path, duplicates, size, incomplete, expiry, tokens)");
        } finally {
            for (File file : books.listFiles()) file.delete();
            books.delete();
        }
    }
}
