package com.readeros.simple;

import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

public final class ReaderCatalogSmoke {
    private static void require(boolean ok, String message) { if (!ok) throw new AssertionError(message); }
    private static ReaderCatalog.Availability installed(String... ids) {
        Set<String> values = new HashSet<>(Arrays.asList(ids));
        return reader -> values.contains(reader.id);
    }
    public static void main(String[] args) {
        require(ReaderCatalog.ALL.length == 5, "reader set changed");
        Set<String> ids = new HashSet<>();
        Set<String> packages = new HashSet<>();
        for (ReaderCatalog.Reader reader : ReaderCatalog.ALL) {
            require(ids.add(reader.id), "duplicate ID");
            require(reader.installUrl.startsWith("https://"), "non-HTTPS install source");
            for (String name : reader.packages) require(packages.add(name), "duplicate package");
        }
        require(packages.contains("org.koreader.launcher"), "KOReader ID missing");
        require(packages.contains("com.amazon.kindle"), "Kindle ID missing");
        require(packages.contains("com.overdrive.mobile.android.libby"), "Libby ID missing");
        require(packages.contains("com.google.android.apps.books"), "Play Books ID missing");
        require(packages.contains("com.flyersoft.moonreader"), "Moon+ free ID missing");
        require(packages.contains("com.flyersoft.moonreaderp"), "Moon+ Pro ID missing");
        ReaderCatalog.Reader moon = ReaderCatalog.find("moon");
        require("com.flyersoft.moonreaderp".equals(ReaderCatalog.launchablePackage(moon,
            name -> name.equals("com.flyersoft.moonreaderp"))), "Moon+ Pro not detected");
        require("com.flyersoft.moonreader".equals(ReaderCatalog.launchablePackage(moon,
            name -> name.equals("com.flyersoft.moonreader"))), "Moon+ free fallback missing");
        require(ReaderCatalog.launchablePackage(moon, name -> false) == null,
            "unavailable Moon+ incorrectly launchable");
        require(ReaderCatalog.preferred(null, installed("koreader", "kindle")).id.equals("koreader"),
            "KOReader default changed");
        require(ReaderCatalog.preferred(null, installed("kindle")).id.equals("kindle"),
            "installed reader not selected on first run");
        require(ReaderCatalog.preferred(null, installed()) == null, "missing reader not handled");
        require(ReaderCatalog.preferred("kindle", installed("koreader")).id.equals("kindle"),
            "unavailable user choice silently replaced");
        String saved = "kindle"; // Simulate a saved ID read after activity recreation.
        require(ReaderCatalog.preferred(saved, installed("kindle")).id.equals("kindle"), "saved choice lost");
        saved = "libby";
        require(ReaderCatalog.preferred(saved, installed("kindle", "libby")).id.equals("libby"),
            "changed choice ignored");
        Set<String> favorites = new HashSet<>(Arrays.asList("koreader", "kindle", "moon"));
        List<ReaderCatalog.Reader> visible = ReaderCatalog.visibleFavorites(favorites,
            ReaderCatalog.find("koreader"), installed("koreader", "kindle"));
        require(visible.size() == 1 && visible.get(0).id.equals("kindle"),
            "missing or primary favorite visible");
        require(ReaderCatalog.visibleFavorites(new HashSet<>(), null, installed("kindle")).isEmpty(),
            "empty favorites not hidden");
        System.out.println("Reader model: PASS (IDs, defaults, changed/missing preference, favorites)");
    }
}
