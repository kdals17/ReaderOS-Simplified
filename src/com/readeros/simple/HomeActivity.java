package com.readeros.simple;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ClipboardManager;
import android.content.ClipData;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.net.Uri;
import android.os.Bundle;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.io.File;
import java.util.List;

/** Stock Android HOME. KOReader owns the library, history, and reading state. */
public final class HomeActivity extends Activity {
    private static final int PAPER = ReaderStyle.PAPER;
    private static final int INK = ReaderStyle.INK;
    private static final int MUTED = ReaderStyle.MUTED;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private SendBooksServer receiver;
    private ReaderApps readerApps;
    private Button readButton;
    private TextView readHint;
    private LinearLayout favoritesGroup;
    private String lastReaderLayoutKey;
    private TextView status;
    private Button transfer;
    private Button stop;
    private final Runnable refresh = new Runnable() {
        @Override public void run() {
            updateTransferStatus();
            if (receiver != null) handler.postDelayed(this, 2000);
        }
    };

    private int dp(int n) { return ReaderStyle.dp(this, n); }
    private TextView text(String value, int sp, int color, boolean bold) {
        TextView view = ReaderStyle.text(this, value, sp, color, false);
        if (bold) view.setTypeface(null, 1);
        return view;
    }
    private Button button(String label, int color, int textColor, int height) {
        return ReaderStyle.button(this, label, color, textColor, 0, height, 17);
    }
    private LinearLayout.LayoutParams topMargin(int height, int margin) {
        LinearLayout.LayoutParams params = ReaderStyle.below(this, margin);
        params.height = height;
        params.topMargin = dp(margin);
        return params;
    }

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().setDecorFitsSystemWindows(true);
        readerApps = new ReaderApps(this);
        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(PAPER);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(dp(24), dp(24), dp(24), dp(36));
        scroll.addView(root);

        TextView brand = ReaderStyle.label(this, "READEROS  /  YOUR READING SPACE");
        root.addView(brand);
        root.addView(ReaderStyle.rule(this), topMargin(dp(1), 15));
        TextView title = ReaderStyle.text(this, "Settle in and read.", 34, INK, true);
        root.addView(title, topMargin(-2, 19));
        TextView subtitle = text("A quiet place for the books you love.", 15, MUTED, false);
        root.addView(subtitle, topMargin(-2, 5));

        LinearLayout readCard = new LinearLayout(this);
        readCard.setOrientation(LinearLayout.VERTICAL);
        readCard.setPadding(dp(20), dp(16), dp(20), dp(17));
        readCard.setBackground(ReaderStyle.shape(this, ReaderStyle.SURFACE, ReaderStyle.LINE, 18));
        LinearLayout.LayoutParams cardParams = topMargin(-2, 20);
        root.addView(readCard, cardParams);
        readCard.addView(ReaderStyle.label(this, "READ"));
        TextView readTitle = ReaderStyle.text(this, "Your next chapter", 27, INK, true);
        readCard.addView(readTitle, topMargin(-2, 8));
        readHint = text("Choose a reading app in ReaderOS Settings.", 15, MUTED, false);
        readHint.setLineSpacing(dp(3), 1f);
        readCard.addView(readHint, topMargin(-2, 5));
        readButton = button("Read", INK, Color.WHITE, 66);
        readButton.setTextSize(19);
        readButton.setOnClickListener(v -> launchReader(readerApps.preferred()));
        readCard.addView(readButton, topMargin(-2, 17));
        favoritesGroup = new LinearLayout(this);
        favoritesGroup.setOrientation(LinearLayout.VERTICAL);
        favoritesGroup.setVisibility(View.GONE);
        readCard.addView(favoritesGroup, topMargin(-2, 13));

        root.addView(ReaderStyle.rule(this), topMargin(dp(1), 23));
        TextView section = ReaderStyle.label(this, "SEND BOOKS");
        root.addView(section, topMargin(-2, 16));
        TextView transferHint = text("Move EPUB or PDF books from your phone or computer on the same Wi-Fi. Find them in /Books with KOReader.", 15, MUTED, false);
        transferHint.setLineSpacing(dp(3), 1f);
        root.addView(transferHint, topMargin(-2, 8));
        transfer = ReaderStyle.button(this, "Send Books over Wi-Fi", ReaderStyle.PAPER,
            INK, ReaderStyle.LINE, 52, 15);
        transfer.setOnClickListener(v -> startTransfer());
        root.addView(transfer, topMargin(-2, 12));
        stop = ReaderStyle.button(this, "Stop receiving", ReaderStyle.WASH,
            INK, 0, 48, 15);
        stop.setTextSize(15); stop.setVisibility(View.GONE);
        stop.setOnClickListener(v -> { stopTransfer(); status.setText("Wireless receiving stopped."); });
        root.addView(stop, topMargin(-2, 8));

        status = text("Books stay on this tablet in /Books.", 13, MUTED, false);
        root.addView(status, topMargin(-2, 10));
        root.addView(ReaderStyle.rule(this), topMargin(dp(1), 21));
        Button settings = ReaderStyle.button(this, "ReaderOS Settings  ›", PAPER,
            MUTED, 0, 48, 15);
        settings.setTextSize(15);
        settings.setOnClickListener(v -> openReaderSettings());
        root.addView(settings, topMargin(-2, 4));
        setContentView(scroll);
    }

    private void openReaderSettings() {
        Intent intent = new Intent(this, ReaderSettingsActivity.class);
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        startActivity(intent);
    }

    private void launchReader(ReaderCatalog.Reader reader) {
        Intent launch = readerApps.launchIntent(reader);
        if (launch == null) {
            status.setText(reader == null ? "Choose a reading app in ReaderOS Settings."
                : reader.name + " is unavailable. Choose a reader in Settings.");
            updateReaderControls();
            openReaderSettings();
            return;
        }
        try { startActivity(launch); }
        catch (RuntimeException e) {
            status.setText("Could not open " + reader.name + ". Check its installation in Settings.");
            updateReaderControls();
        }
    }

    private void updateReaderControls() {
        ReaderCatalog.Reader preferred = readerApps.preferred();
        boolean ready = preferred != null && readerApps.canLaunch(preferred);
        List<ReaderCatalog.Reader> favorites = ReaderCatalog.visibleFavorites(
            readerApps.favorites(), preferred, readerApps::canLaunch);
        StringBuilder layoutKey = new StringBuilder(preferred == null ? "none" : preferred.id)
            .append(':').append(ready);
        for (ReaderCatalog.Reader reader : favorites) layoutKey.append(':').append(reader.id);
        if (layoutKey.toString().equals(lastReaderLayoutKey)) return;
        lastReaderLayoutKey = layoutKey.toString();
        readButton.setText(ready ? "Read in " + preferred.name : "Choose a reader");
        readButton.setContentDescription(ready ? "Open " + preferred.name : "Choose a reading application");
        readHint.setText(ready ? "Open " + preferred.name + " to continue reading."
            : preferred == null ? "Choose a reading app in ReaderOS Settings."
            : preferred.name + " is unavailable. Choose an installed reader in Settings.");
        favoritesGroup.removeAllViews();
        if (!favorites.isEmpty()) {
            favoritesGroup.addView(ReaderStyle.rule(this), topMargin(dp(1), 0));
            favoritesGroup.addView(ReaderStyle.label(this, "ALSO OPEN"), topMargin(-2, 15));
        }
        for (int i = 0; i < favorites.size(); i += 2) {
            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            for (int j = i; j < Math.min(i + 2, favorites.size()); j++) {
                ReaderCatalog.Reader reader = favorites.get(j);
                Button shortcut = ReaderStyle.button(this, reader.name, ReaderStyle.WASH,
                    INK, 0, 52, 14);
                shortcut.setOnClickListener(v -> launchReader(reader));
                LinearLayout.LayoutParams cell = new LinearLayout.LayoutParams(0, -2, 1f);
                if (j > i) cell.leftMargin = dp(8);
                row.addView(shortcut, cell);
            }
            if (i + 1 >= favorites.size()) row.addView(new View(this),
                new LinearLayout.LayoutParams(0, dp(1), 1f));
            favoritesGroup.addView(row, topMargin(-2, 9));
        }
        favoritesGroup.setVisibility(favorites.isEmpty() ? View.GONE : View.VISIBLE);
    }

    private void openSettings(Intent intent) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        startActivity(intent);
    }

    @Override protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent); setIntent(intent);
    }
    @Override protected void onResume() {
        super.onResume();
        updateReaderControls();
        handler.removeCallbacks(refresh);
        if (receiver != null) handler.post(refresh);
    }
    @Override protected void onPause() {
        handler.removeCallbacks(refresh);
        super.onPause();
    }

    private void startTransfer() {
        if (receiver != null && receiver.isRunning()) { showTransfer(); return; }
        stopTransfer();
        if (!Environment.isExternalStorageManager()) {
            status.setText("Allow ReaderOS all-files access, then return and tap Send Books again.");
            try {
                openSettings(new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                    Uri.parse("package:" + getPackageName())));
            } catch (RuntimeException e) {
                openSettings(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION));
            }
            return;
        }
        if ("DEVICE-IP".equals(SendBooksServer.localAddress())) {
            status.setText("Connect this tablet to Wi-Fi, then try again."); return;
        }
        try {
            receiver = SendBooksServer.start(new File(Environment.getExternalStorageDirectory(), "Books"),
                name -> runOnUiThread(() -> updateTransferStatus()));
            transfer.setText("Show transfer link");
            stop.setVisibility(View.VISIBLE);
            handler.removeCallbacks(refresh); handler.post(refresh);
            showTransfer();
        } catch (Exception e) {
            status.setText("Could not start receiving: " + e.getMessage());
        }
    }

    private void updateTransferStatus() {
        if (receiver == null) return;
        if (!receiver.address().equals(SendBooksServer.localAddress())) {
            stopTransfer(); status.setText("Wi-Fi changed. Tap Send Books to start a new link."); return;
        }
        if (!receiver.isRunning()) {
            stopTransfer(); status.setText("Transfer session ended. Tap Send Books to start again."); return;
        }
        long minutes = (receiver.remainingSeconds() + 59) / 60;
        int count = receiver.importedCount();
        status.setText("Receiving: " + count + " book" + (count == 1 ? "" : "s")
            + " received · " + minutes + " min left");
    }

    private void showTransfer() {
        if (receiver == null || !receiver.isRunning()) { stopTransfer(); return; }
        String link = "http://" + receiver.address() + ":8765/?code=" + receiver.code();
        ScrollView scroll = new ScrollView(this);
        LinearLayout body = new LinearLayout(this);
        body.setOrientation(LinearLayout.VERTICAL); body.setPadding(dp(18), dp(12), dp(18), dp(10));
        scroll.addView(body);
        TextView instructions = text("1. Keep this screen open on the tablet.\n2. On another device, join the same Wi-Fi.\n3. Scan this code or enter the address below.\n4. Choose EPUB or PDF files and tap Send books.", 15, INK, false);
        instructions.setLineSpacing(dp(5), 1f);
        body.addView(instructions);
        try {
            boolean[][] qr = QrCodeV5.encode(link);
            int scale = 6, margin = 4, side = (qr.length + margin * 2) * scale;
            Bitmap bitmap = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888);
            Canvas canvas = new Canvas(bitmap); canvas.drawColor(Color.WHITE);
            Paint ink = new Paint(); ink.setColor(Color.BLACK);
            for (int y = 0; y < qr.length; y++) for (int x = 0; x < qr.length; x++)
                if (qr[y][x]) canvas.drawRect((x+margin)*scale, (y+margin)*scale,
                    (x+margin+1)*scale, (y+margin+1)*scale, ink);
            ImageView image = new ImageView(this); image.setImageBitmap(bitmap);
            image.setContentDescription("QR code for the temporary book transfer address");
            body.addView(image, topMargin(dp(220), 12));
        } catch (RuntimeException e) {
            body.addView(text("QR unavailable. Use the address below.", 14, MUTED, false));
        }
        TextView url = text(link, 15, INK, true);
        url.setTextIsSelectable(true); url.setGravity(Gravity.CENTER);
        body.addView(url, topMargin(-2, 8));
        TextView note = text("Temporary link · 15 minutes · 50 MB per file · trusted Wi-Fi only", 13, MUTED, false);
        note.setGravity(Gravity.CENTER);
        body.addView(note, topMargin(-2, 12));
        new AlertDialog.Builder(this).setTitle("Send Books").setView(scroll)
            .setNegativeButton("Stop", (d, w) -> { stopTransfer(); status.setText("Wireless receiving stopped."); })
            .setNeutralButton("Copy link", (d, w) -> {
                ClipboardManager clipboard = (ClipboardManager) getSystemService(CLIPBOARD_SERVICE);
                if (clipboard != null) clipboard.setPrimaryClip(ClipData.newPlainText("ReaderOS transfer", link));
            }).setPositiveButton("Done", null).show();
    }

    private void stopTransfer() {
        handler.removeCallbacks(refresh);
        if (receiver != null) { receiver.stop(); receiver = null; }
        if (transfer != null) transfer.setText("Send Books over Wi-Fi");
        if (stop != null) stop.setVisibility(View.GONE);
    }
    @Override protected void onDestroy() { stopTransfer(); super.onDestroy(); }
}
