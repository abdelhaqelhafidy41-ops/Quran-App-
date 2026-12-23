package com.abdelhaq.quran.alkarim;

/** ويدجت الورد والختمة. */
public class WirdWidgetProvider extends InfoWidgetProvider {
    @Override
    protected int layout() {
        return R.layout.widget_wird;
    }

    @Override
    protected String key() {
        return "wird";
    }
}
