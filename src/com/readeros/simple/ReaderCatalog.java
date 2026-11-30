package com.readeros.simple;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Set;

/** The complete, frozen v0.3 set of supported readers. No document intents. */
final class ReaderCatalog {
    static final class Reader {
        final String id;
        final String name;
        final String purpose;
        final String installUrl;
        final String[] packages;
        Reader(String id, String name, String purpose, String installUrl, String... packages) {
            this.id = id; this.name = name; this.purpose = purpose;
            this.installUrl = installUrl; this.packages = packages;
        }
    }
    interface Availability { boolean canLaunch(Reader reader); }
    interface PackageAvailability { boolean canLaunch(String packageName); }
    static final Reader[] ALL = {
        new Reader("koreader", "KOReader", "Local EPUB and PDF books",
            "https://github.com/koreader/koreader/releases", "org.koreader.launcher"),
        new Reader("kindle", "Amazon Kindle", "Purchased Kindle books",
            "https://play.google.com/store/apps/details?id=com.amazon.kindle", "com.amazon.kindle"),
        new Reader("libby", "Libby", "Library books and audiobooks",
            "https://play.google.com/store/apps/details?id=com.overdrive.mobile.android.libby",
            "com.overdrive.mobile.android.libby"),
        new Reader("playbooks", "Google Play Books", "Google account book collections",
            "https://play.google.com/store/apps/details?id=com.google.android.apps.books",
            "com.google.android.apps.books"),
        new Reader("moon", "Moon+ Reader", "Local books with reading controls",
            "https://play.google.com/store/apps/details?id=com.flyersoft.moonreader",
            "com.flyersoft.moonreaderp", "com.flyersoft.moonreader")
    };
    private ReaderCatalog() { }
    static Reader find(String id) {
        if (id == null) return null;
        for (Reader reader : ALL) if (reader.id.equals(id)) return reader;
        return null;
    }
    static String launchablePackage(Reader reader, PackageAvailability availability) {
        if (reader == null) return null;
        for (String name : reader.packages) if (availability.canLaunch(name)) return name;
        return null;
    }
    static Reader preferred(String savedId, Availability availability) {
        Reader saved = find(savedId);
        if (saved != null) return saved; // Preserve an unavailable user choice until they change it.
        for (Reader reader : ALL) if (availability.canLaunch(reader)) return reader;
        return null;
    }
    static List<Reader> visibleFavorites(Set<String> ids, Reader preferred, Availability availability) {
        if (ids == null || ids.isEmpty()) return Collections.emptyList();
        List<Reader> result = new ArrayList<>();
        for (Reader reader : ALL) {
            if (ids.contains(reader.id) && reader != preferred && availability.canLaunch(reader))
                result.add(reader);
        }
        return result;
    }
}
