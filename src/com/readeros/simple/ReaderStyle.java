package com.readeros.simple;

import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

/** A small, shared visual language for the two ReaderOS screens. */
final class ReaderStyle {
    static final int PAPER = 0xfff6f2e9;
    static final int SURFACE = 0xfffffdf8;
    static final int INK = 0xff292722;
    static final int MUTED = 0xff716c62;
    static final int ACCENT = 0xff765744;
    static final int LINE = 0xffd9d0c3;
    static final int WASH = 0xffeee8dc;

    private ReaderStyle() { }

    static int dp(Context context, int n) {
        return Math.round(n * context.getResources().getDisplayMetrics().density);
    }

    static TextView text(Context context, String value, int size, int color, boolean serif) {
        TextView view = new TextView(context);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        if (serif) view.setTypeface(Typeface.SERIF, Typeface.NORMAL);
        return view;
    }

    static TextView label(Context context, String value) {
        TextView view = text(context, value, 12, ACCENT, false);
        view.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        view.setLetterSpacing(0.13f);
        return view;
    }

    static GradientDrawable shape(Context context, int fill, int border, int radius) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(fill);
        drawable.setCornerRadius(dp(context, radius));
        if (border != 0) drawable.setStroke(dp(context, 1), border);
        return drawable;
    }

    static Button button(Context context, String value, int fill, int foreground,
            int border, int height, int size) {
        Button view = new Button(context);
        view.setText(value);
        view.setAllCaps(false);
        view.setTextSize(size);
        view.setSingleLine(false);
        view.setTextColor(foreground);
        view.setGravity(Gravity.CENTER);
        view.setMinHeight(dp(context, height));
        view.setPadding(dp(context, 12), dp(context, 10), dp(context, 12), dp(context, 10));
        view.setBackground(new RippleDrawable(ColorStateList.valueOf(0x22765744),
            shape(context, fill, border, 13), null));
        return view;
    }

    static View rule(Context context) {
        View line = new View(context);
        line.setBackgroundColor(LINE);
        return line;
    }

    static LinearLayout.LayoutParams below(Context context, int top) {
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
        params.topMargin = dp(context, top);
        return params;
    }
}
