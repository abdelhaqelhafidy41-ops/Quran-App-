package com.abdelhaq.quran.alkarim;

/** ويدجت التاريخ الهجري والمناسبة القادمة (عنصر لكل يوم). */
public class HijriWidgetProvider extends InfoWidgetProvider {
    @Override
    protected int layout() {
        return R.layout.widget_hijri;
    }

    @Override
    protected String key() {
        return "hijri";
    }

    @Override
    protected boolean perDay() {
        return true;
    }
}
