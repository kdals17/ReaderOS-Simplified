package com.readeros.simple;

import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.provider.Settings;
import java.util.HashSet;
import java.util.Set;

/** Android package visibility, normal app launch, and local preference storage. */
final class ReaderApps {
    private static final String PREFS = "reader_choices";
    private static final String PREFERRED = "preferred";
    private static final String FAVORITES = "favorites";
    private final Context context;
    ReaderApps(Context context) { this.context = context; }
    ReaderCatalog.Reader preferred() {
        return ReaderCatalog.preferred(context.getSharedPreferences(PREFS, 0)
            .getString(PREFERRED, null), this::canLaunch);
    }
    void setPreferred(ReaderCatalog.Reader reader) {
        context.getSharedPreferences(PREFS, 0).edit().putString(PREFERRED, reader.id).apply();
    }
    Set<String> favorites() {
        return new HashSet<>(context.getSharedPreferences(PREFS, 0)
            .getStringSet(FAVORITES, java.util.Collections.emptySet()));
    }
    void setFavorite(ReaderCatalog.Reader reader, boolean favorite) {
        Set<String> values = favorites();
        if (favorite) values.add(reader.id); else values.remove(reader.id);
        context.getSharedPreferences(PREFS, 0).edit().putStringSet(FAVORITES, values).apply();
    }
    Intent launchIntent(ReaderCatalog.Reader reader) {
        if (reader == null) return null;
        PackageManager packages = context.getPackageManager();
        String name = ReaderCatalog.launchablePackage(reader, packageName -> {
            Intent intent = packages.getLaunchIntentForPackage(packageName);
            return intent != null && intent.resolveActivity(packages) != null;
        });
        if (name != null) {
            Intent intent = packages.getLaunchIntentForPackage(name);
            if (intent != null) return intent;
        }
        return null;
    }
    boolean canLaunch(ReaderCatalog.Reader reader) { return launchIntent(reader) != null; }
    String installedPackage(ReaderCatalog.Reader reader) {
        PackageManager packages = context.getPackageManager();
        for (String name : reader.packages) {
            try {
                packages.getPackageInfo(name, PackageManager.MATCH_DISABLED_COMPONENTS);
                return name;
            } catch (PackageManager.NameNotFoundException ignored) { }
        }
        return null;
    }
    String status(ReaderCatalog.Reader reader) {
        if (canLaunch(reader)) return "Installed · ready";
        return installedPackage(reader) == null ? "Not installed" : "Installed · unavailable or disabled";
    }
    static Intent installIntent(ReaderCatalog.Reader reader) {
        return new Intent(Intent.ACTION_VIEW, Uri.parse(reader.installUrl))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
    }
    static Intent appDetailsIntent(String packageName) {
        return new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.parse("package:" + packageName)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
    }
}
