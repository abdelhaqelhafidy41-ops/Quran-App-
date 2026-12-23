package com.abdelhaq.quran.alkarim;

/** ويدجت إحصاءات القراءة (السلسلة ووقت اليوم). */
public class StatsWidgetProvider extends InfoWidgetProvider {
    @Override
    protected int layout() {
        return R.layout.widget_stats;
    }

    @Override
    protected String key() {
        return "stats";
    }
}
