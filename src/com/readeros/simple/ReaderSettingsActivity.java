package com.readeros.simple;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Intent;
import android.content.res.ColorStateList;
import android.os.Bundle;
import android.provider.Settings;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.ScrollView;
import android.widget.TextView;

/** Small preference screen; Android Settings remains a separate standard task. */
public final class ReaderSettingsActivity extends Activity {
    private static final int PAPER = ReaderStyle.PAPER;
    private static final int INK = ReaderStyle.INK;
    private static final int MUTED = ReaderStyle.MUTED;
    private ReaderApps apps;
    private int dp(int n) { return ReaderStyle.dp(this, n); }
    private TextView text(String value, int size, int color) {
        return ReaderStyle.text(this, value, size, color, false);
    }
    private LinearLayout.LayoutParams spacing(int top) {
        return ReaderStyle.below(this, top);
    }
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setDecorFitsSystemWindows(true);
        apps = new ReaderApps(this);
    }
    @Override protected void onResume() { super.onResume(); render(); }

    private void render() {
        ScrollView scroll = new ScrollView(this);
        scroll.setFillViewport(true);
        scroll.setBackgroundColor(PAPER);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(24), dp(20), dp(24), dp(36));
        scroll.addView(root);
        Button back = ReaderStyle.button(this, "‹  ReaderOS Home", PAPER,
            ReaderStyle.ACCENT, 0, 48, 15);
        back.setOnClickListener(v -> finish());
        root.addView(back);
        root.addView(ReaderStyle.rule(this), new LinearLayout.LayoutParams(-1, dp(1)));
        root.addView(ReaderStyle.label(this, "READEROS  /  SETTINGS"), spacing(19));
        TextView title = ReaderStyle.text(this, "Make reading yours.", 32, INK, true);
        root.addView(title, spacing(10));
        TextView guidance = text("Choose one app for Read. Favorites stay close by on Home.", 15, MUTED);
        guidance.setLineSpacing(dp(3), 1f);
        root.addView(guidance, spacing(7));
        root.addView(ReaderStyle.label(this, "YOUR READERS"), spacing(22));

        LinearLayout list = new LinearLayout(this);
        list.setOrientation(LinearLayout.VERTICAL);
        list.setPadding(dp(16), dp(1), dp(16), dp(2));
        list.setBackground(ReaderStyle.shape(this, ReaderStyle.SURFACE, ReaderStyle.LINE, 18));
        root.addView(list, spacing(11));
        ReaderCatalog.Reader preferred = apps.preferred();
        boolean first = true;
        for (ReaderCatalog.Reader reader : ReaderCatalog.ALL) {
            if (!first) list.addView(ReaderStyle.rule(this), spacing(0));
            first = false;
            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.VERTICAL);
            row.setPadding(dp(2), dp(12), dp(2), dp(10));
            list.addView(row);
            boolean ready = apps.canLaunch(reader);
            TextView name = ReaderStyle.text(this, reader.name, 19,
                ready ? INK : MUTED, true);
            row.addView(name);
            row.addView(text(reader.purpose, 13, MUTED), spacing(2));
            String status = apps.status(reader);
            TextView state = text(status, 13, ready ? ReaderStyle.ACCENT : 0xff895c43);
            row.addView(state, spacing(5));
            LinearLayout actions = new LinearLayout(this);
            actions.setOrientation(LinearLayout.HORIZONTAL);
            row.addView(actions, spacing(5));
            RadioButton choice = new RadioButton(this);
            choice.setText("Use for Read"); choice.setTextSize(15); choice.setTextColor(INK);
            choice.setSingleLine(false);
            choice.setMinHeight(dp(48)); choice.setChecked(reader == preferred);
            choice.setContentDescription("Use " + reader.name + " for Read");
            choice.setButtonTintList(ColorStateList.valueOf(ReaderStyle.ACCENT));
            choice.setEnabled(ready);
            choice.setOnClickListener(v -> { apps.setPreferred(reader); render(); });
            actions.addView(choice, new LinearLayout.LayoutParams(0, -2, 1f));
            CheckBox favorite = new CheckBox(this);
            favorite.setText("Favorite"); favorite.setTextSize(15);
            favorite.setSingleLine(false);
            favorite.setContentDescription("Favorite shortcut for " + reader.name);
            favorite.setTextColor(INK); favorite.setMinHeight(dp(48));
            favorite.setButtonTintList(ColorStateList.valueOf(ReaderStyle.ACCENT));
            favorite.setChecked(apps.favorites().contains(reader.id));
            favorite.setEnabled(ready);
            favorite.setOnCheckedChangeListener((button, checked) -> apps.setFavorite(reader, checked));
            actions.addView(favorite, new LinearLayout.LayoutParams(0, -2, 1f));
            if (!ready) {
                boolean present = status.startsWith("Installed");
                Button install = ReaderStyle.button(this,
                    present ? "Open app settings" : "Official install page",
                    ReaderStyle.SURFACE, ReaderStyle.ACCENT, ReaderStyle.LINE, 48, 14);
                install.setOnClickListener(v -> {
                    if (present) {
                        String packageName = apps.installedPackage(reader);
                        if (packageName == null) { showLink(reader); return; }
                        try { startActivity(ReaderApps.appDetailsIntent(packageName)); }
                        catch (RuntimeException error) { showLink(reader); }
                    } else showLink(reader);
                });
                row.addView(install, spacing(4));
            }
        }
        TextView note = text("For books sent to /Books, KOReader is recommended. Other readers manage their own libraries and accounts.", 14, MUTED);
        note.setLineSpacing(dp(3), 1f);
        root.addView(note, spacing(16));
        root.addView(ReaderStyle.rule(this), spacing(21));
        root.addView(ReaderStyle.label(this, "DEVICE"), spacing(16));
        Button system = ReaderStyle.button(this, "Android system Settings  ›",
            PAPER, INK, 0, 48, 15);
        system.setOnClickListener(v -> {
            Intent intent = new Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            try { startActivity(intent); }
            catch (RuntimeException e) { new AlertDialog.Builder(this).setMessage("Android Settings is unavailable.").setPositiveButton("OK", null).show(); }
        });
        root.addView(system, spacing(5));
        root.addView(text("ReaderOS Simplified 1.0", 12, MUTED), spacing(20));
        setContentView(scroll);
    }

    private void showLink(ReaderCatalog.Reader reader) {
        TextView link = text(reader.installUrl, 14, INK);
        link.setTextIsSelectable(true); link.setPadding(dp(16), dp(12), dp(16), dp(12));
        new AlertDialog.Builder(this)
            .setTitle("Install " + reader.name)
            .setMessage("Open the official source. After installation, return here to select the reader.")
            .setView(link)
            .setNegativeButton("Cancel", null)
            .setNeutralButton("Copy link", (dialog, which) -> {
                ClipboardManager clipboard = (ClipboardManager) getSystemService(CLIPBOARD_SERVICE);
                if (clipboard != null) clipboard.setPrimaryClip(ClipData.newPlainText(reader.name, reader.installUrl));
            })
            .setPositiveButton("Open", (dialog, which) -> {
                try { startActivity(ReaderApps.installIntent(reader)); }
                catch (RuntimeException error) {
                    new AlertDialog.Builder(this).setTitle("No browser available")
                        .setMessage("Copy the official link and open it on a device with a browser.")
                        .setPositiveButton("OK", null).show();
                }
            }).show();
    }
}
