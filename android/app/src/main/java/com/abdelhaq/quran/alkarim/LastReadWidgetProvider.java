package com.abdelhaq.quran.alkarim;

/** ويدجت متابعة القراءة (آخر سورة وآية). */
public class LastReadWidgetProvider extends InfoWidgetProvider {
    @Override
    protected int layout() {
        return R.layout.widget_last;
    }

    @Override
    protected String key() {
        return "last";
    }
}
