package com.abdelhaq.quran.alkarim;

/** ويدجت آية اليوم (عنصر لكل يوم). */
public class AyahWidgetProvider extends InfoWidgetProvider {
    @Override
    protected int layout() {
        return R.layout.widget_ayah;
    }

    @Override
    protected String key() {
        return "ayah";
    }

    @Override
    protected boolean perDay() {
        return true;
    }
}
