package com.spidey.rp;

import android.app.Activity;
import android.os.Bundle;
import android.widget.TextView;

public class MainActivity extends Activity {
    static {
        System.loadLibrary("rp_native");
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        TextView view = new TextView(this);
        view.setText("Rp native library loaded.");
        view.setTextSize(18);
        view.setPadding(32, 32, 32, 32);
        setContentView(view);
    }
}
