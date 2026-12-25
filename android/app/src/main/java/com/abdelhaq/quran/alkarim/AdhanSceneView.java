package com.abdelhaq.quran.alkarim;

import android.animation.ValueAnimator;
import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.PorterDuff;
import android.graphics.PorterDuffXfermode;
import android.graphics.RadialGradient;
import android.graphics.Shader;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.Random;

/**
 * مشاهد ملء الشاشة الخمسة المرسومة برمجيًا (بلا صور خارجية): غروب ذهبي، ليل مكة
 * بالمآذن المضاءة، فجر فيروزي، هلال بنفسجي بنوافذ متوهجة، ونهار سماوي بأقواس.
 * الرقم ٠ يعني الصورة الأصلية (لا يُستدعى هذا الصنف لها). النصوص (العنوان والوصف)
 * تُرسم فوق المشهد مع تدرّج سفلي مظلّل لتبقى واضحة.
 */
final class AdhanSceneView {

    static final int STYLE_SUNSET = 1;  // غروب ذهبي
    static final int STYLE_MAKKAH = 2;  // ليل مكة والأضواء
    static final int STYLE_FAJR = 3;    // فجر فيروزي
    static final int STYLE_CRESCENT = 4; // هلال بنفسجي
    static final int STYLE_DAY = 5;     // نهار سماوي

    private AdhanSceneView() {
    }

    /** يبني المشهد كاملًا: رسم المشهد + توهّج نابض خفيف + نصوص الأذان. */
    static View create(Context ctx, int style, String title, String body) {
        FrameLayout root = new FrameLayout(ctx);
        root.setLayoutParams(new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        SceneView scene = new SceneView(ctx);
        scene.style = Math.max(STYLE_SUNSET, Math.min(STYLE_DAY, style));
        scene.setLayoutParams(new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        root.addView(scene);

        PulseGlow glow = new PulseGlow(ctx);
        glow.style = scene.style;
        glow.setLayoutParams(new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        root.addView(glow);

        // تدرّج سفلي يظلّل منطقة النص حتى يبقى واضحًا على أي مشهد.
        View scrim = new View(ctx);
        android.graphics.drawable.GradientDrawable gd =
                new android.graphics.drawable.GradientDrawable(
                        android.graphics.drawable.GradientDrawable.Orientation.TOP_BOTTOM,
                        new int[]{0x00000000, 0xB3000000});
        scrim.setBackground(gd);
        FrameLayout.LayoutParams sp = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT);
        sp.gravity = Gravity.BOTTOM;
        scrim.setLayoutParams(sp);
        root.addView(scrim);

        LinearLayout col = new LinearLayout(ctx);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setGravity(Gravity.CENTER_HORIZONTAL);
        int pad = dp(ctx, 28);
        col.setPadding(pad, pad, pad, pad);
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.gravity = Gravity.BOTTOM;
        col.setLayoutParams(lp);

        TextView t = new TextView(ctx);
        t.setText(title == null || title.isEmpty() ? "حان الآن موعد الصلاة" : title);
        t.setTextColor(Color.WHITE);
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, 34);
        t.setTypeface(android.graphics.Typeface.DEFAULT_BOLD);
        t.setGravity(Gravity.CENTER);
        t.setShadowLayer(14, 0, 3, 0xCC000000);
        col.addView(t);

        if (body != null && !body.isEmpty()) {
            TextView b = new TextView(ctx);
            b.setText(body);
            b.setTextColor(0xFFF2F2F2);
            b.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
            b.setGravity(Gravity.CENTER);
            b.setShadowLayer(10, 0, 2, 0xCC000000);
            LinearLayout.LayoutParams bp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            bp.topMargin = dp(ctx, 10);
            b.setLayoutParams(bp);
            col.addView(b);
        }

        TextView hint = new TextView(ctx);
        hint.setText("انقر للإغلاق");
        hint.setTextColor(0xCCFFFFFF);
        hint.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        hint.setGravity(Gravity.CENTER);
        LinearLayout.LayoutParams hp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        hp.topMargin = dp(ctx, 18);
        hint.setLayoutParams(hp);
        col.addView(hint);

        root.addView(col);
        return root;
    }

    private static int dp(Context c, float v) {
        return Math.round(TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v,
                c.getResources().getDisplayMetrics()));
    }

    // ------------------------------------------------------------ المشهد نفسه

    private static final class SceneView extends View {
        int style = STYLE_SUNSET;
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path path = new Path();
        private final float[] starX = new float[48];
        private final float[] starY = new float[48];
        private final float[] starR = new float[48];

        SceneView(Context c) {
            super(c);
            Random rnd = new Random(20261225L);
            for (int i = 0; i < starX.length; i++) {
                starX[i] = rnd.nextFloat();
                starY[i] = rnd.nextFloat() * 0.55f;
                starR[i] = 0.8f + rnd.nextFloat() * 1.8f;
            }
        }

        @Override
        protected void onDraw(Canvas cv) {
            float w = getWidth();
            float h = getHeight();
            if (w <= 0 || h <= 0) return;
            switch (style) {
                case STYLE_MAKKAH: drawMakkah(cv, w, h); break;
                case STYLE_FAJR: drawFajr(cv, w, h); break;
                case STYLE_CRESCENT: drawCrescentScene(cv, w, h); break;
                case STYLE_DAY: drawDay(cv, w, h); break;
                default: drawSunset(cv, w, h); break;
            }
        }

        // ---------------------------------------------------------- أدوات رسم

        private void sky(Canvas cv, float w, float h, int... colors) {
            paint.setXfermode(null);
            paint.setShader(new LinearGradient(0, 0, 0, h, colors, null, Shader.TileMode.CLAMP));
            paint.setStyle(Paint.Style.FILL);
            cv.drawRect(0, 0, w, h, paint);
            paint.setShader(null);
        }

        private void glow(Canvas cv, float cx, float cy, float r, int inner, int outer) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(new RadialGradient(cx, cy, r, inner, outer, Shader.TileMode.CLAMP));
            cv.drawCircle(cx, cy, r, paint);
            paint.setShader(null);
        }

        private void stars(Canvas cv, float w, float h, int color) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setColor(color);
            for (int i = 0; i < starX.length; i++) {
                cv.drawCircle(starX[i] * w, starY[i] * h, starR[i], paint);
            }
        }

        private void circle(Canvas cv, float cx, float cy, float r, int color) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(color);
            cv.drawCircle(cx, cy, r, paint);
        }

        /** هلال: دائرة يُقتطع منها دائرة مزاحة داخل طبقة مستقلة. */
        private void crescent(Canvas cv, float cx, float cy, float r, int color) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(color);
            int save = cv.saveLayer(cx - r * 1.4f, cy - r * 1.4f, cx + r * 1.4f, cy + r * 1.4f, null);
            cv.drawCircle(cx, cy, r, paint);
            paint.setXfermode(new PorterDuffXfermode(PorterDuff.Mode.SRC_OUT));
            cv.drawCircle(cx + r * 0.45f, cy - r * 0.22f, r * 0.82f, paint);
            paint.setXfermode(null);
            cv.restoreToCount(save);
        }

        /** قبة على قاعدة [baseY] بقطر [r] وارتفاع [domeH]. */
        private void dome(Canvas cv, float cx, float baseY, float r, float domeH, int color) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(color);
            path.reset();
            path.moveTo(cx - r, baseY);
            path.cubicTo(cx - r * 0.92f, baseY - domeH * 0.55f,
                    cx - r * 0.38f, baseY - domeH * 0.96f, cx, baseY - domeH);
            path.cubicTo(cx + r * 0.38f, baseY - domeH * 0.96f,
                    cx + r * 0.92f, baseY - domeH * 0.55f, cx + r, baseY);
            path.close();
            cv.drawPath(path, paint);
            // هلال صغير أعلى القبة.
            float finialY = baseY - domeH;
            paint.setStrokeWidth(Math.max(2f, r * 0.05f));
            paint.setStyle(Paint.Style.STROKE);
            cv.drawLine(cx, finialY, cx, finialY - r * 0.34f, paint);
            paint.setStyle(Paint.Style.FILL);
            crescent(cv, cx, finialY - r * 0.46f, r * 0.16f, color);
        }

        /** مئذنة: عمود متدرّج، شرفة، وسقف مخروطي بهلال. */
        private void minaret(Canvas cv, float cx, float baseY, float height, float width, int color) {
            float topY = baseY - height;
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(color);
            path.reset();
            path.moveTo(cx - width * 0.62f, baseY);
            path.lineTo(cx - width * 0.4f, topY + height * 0.16f);
            path.lineTo(cx + width * 0.4f, topY + height * 0.16f);
            path.lineTo(cx + width * 0.62f, baseY);
            path.close();
            cv.drawPath(path, paint);
            // الشرفة.
            float balY = topY + height * 0.16f;
            cv.drawRect(cx - width * 0.85f, balY - height * 0.035f,
                    cx + width * 0.85f, balY + height * 0.02f, paint);
            // الغرفة العلوية.
            cv.drawRect(cx - width * 0.42f, topY + height * 0.045f,
                    cx + width * 0.42f, balY - height * 0.035f, paint);
            // السقف المخروطي.
            path.reset();
            path.moveTo(cx - width * 0.62f, topY + height * 0.045f);
            path.lineTo(cx, topY - height * 0.1f);
            path.lineTo(cx + width * 0.62f, topY + height * 0.045f);
            path.close();
            cv.drawPath(path, paint);
            paint.setStrokeWidth(Math.max(2f, width * 0.09f));
            paint.setStyle(Paint.Style.STROKE);
            cv.drawLine(cx, topY - height * 0.1f, cx, topY - height * 0.18f, paint);
            paint.setStyle(Paint.Style.FILL);
            crescent(cv, cx, topY - height * 0.23f, width * 0.3f, color);
        }

        /** مئذنة رفيعة طويلة كمرجعَي الهلال والنهار: هلال صغير، مخروط طويل، شرفة رفيعة، عمود. */
        private void tallMinaret(Canvas cv, float cx, float baseY, float tipY,
                                 float shaftHalfW, int color) {
            float total = baseY - tipY;
            float coneBaseY = tipY + total * 0.23f;
            float slabHalfW = shaftHalfW * 2.3f;
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(color);
            // العمود متدرّج قليلًا.
            path.reset();
            path.moveTo(cx - shaftHalfW * 1.18f, baseY);
            path.lineTo(cx - shaftHalfW * 0.82f, coneBaseY);
            path.lineTo(cx + shaftHalfW * 0.82f, coneBaseY);
            path.lineTo(cx + shaftHalfW * 1.18f, baseY);
            path.close();
            cv.drawPath(path, paint);
            // الشرفة.
            cv.drawRect(cx - slabHalfW, coneBaseY - total * 0.012f,
                    cx + slabHalfW, coneBaseY + total * 0.02f, paint);
            // المخروط الطويل الرفيع.
            path.reset();
            path.moveTo(cx - slabHalfW * 0.62f, coneBaseY - total * 0.012f);
            path.lineTo(cx, tipY);
            path.lineTo(cx + slabHalfW * 0.62f, coneBaseY - total * 0.012f);
            path.close();
            cv.drawPath(path, paint);
            // ساق الهلال والهلال الصغير أعلى المخروط.
            paint.setStrokeWidth(Math.max(1.6f, shaftHalfW * 0.32f));
            paint.setStyle(Paint.Style.STROKE);
            cv.drawLine(cx, tipY, cx, tipY - total * 0.045f, paint);
            paint.setStyle(Paint.Style.FILL);
            crescent(cv, cx, tipY - total * 0.062f, Math.max(3f, shaftHalfW * 0.95f), color);
        }

        /** عمود مدبّب القمة بجوانب مقوّسة (صف أعمدة واجهة النهار السماوي). */
        private void pointedPillar(Canvas cv, float cx, float baseY, float halfW,
                                   float topY, int color) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(color);
            float shoulderY = topY + (baseY - topY) * 0.42f;
            path.reset();
            path.moveTo(cx - halfW, baseY);
            path.lineTo(cx - halfW, shoulderY);
            path.quadTo(cx - halfW * 0.92f, topY + (baseY - topY) * 0.12f, cx, topY);
            path.quadTo(cx + halfW * 0.92f, topY + (baseY - topY) * 0.12f, cx + halfW, shoulderY);
            path.lineTo(cx + halfW, baseY);
            path.close();
            cv.drawPath(path, paint);
        }

        private void ground(Canvas cv, float w, float h, float topY, int color) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(color);
            path.reset();
            path.moveTo(0, h);
            path.lineTo(0, topY);
            path.quadTo(w * 0.5f, topY - h * 0.015f, w, topY);
            path.lineTo(w, h);
            path.close();
            cv.drawPath(path, paint);
        }

        // ------------------------------------------------------------ المشاهد

        /** ١) غروب ذهبي: شمس منخفضة وقبة ومئذنتان على أفق دافئ. */
        private void drawSunset(Canvas cv, float w, float h) {
            sky(cv, w, h, 0xFF2B1B4D, 0xFF7B2D5B, 0xFFD95D39, 0xFFF7B733);
            float sunX = w * 0.5f;
            float sunY = h * 0.62f;
            float sunR = w * 0.16f;
            glow(cv, sunX, sunY, sunR * 3.1f, 0xFFF9C74F, 0x00F9C74F);
            circle(cv, sunX, sunY, sunR, 0xFFFFE3A3);
            int sil = 0xFF241430;
            float base = h * 0.86f;
            // مبنى رئيسي وقبة.
            paint.setColor(sil);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            cv.drawRect(w * 0.3f, base - h * 0.1f, w * 0.7f, base, paint);
            dome(cv, w * 0.5f, base - h * 0.08f, w * 0.13f, h * 0.17f, sil);
            minaret(cv, w * 0.24f, base, h * 0.42f, w * 0.045f, sil);
            minaret(cv, w * 0.76f, base, h * 0.42f, w * 0.045f, sil);
            ground(cv, w, h, base, 0xFF180B26);
        }

        /** ٢) ليل مكة: سماء ليلية ونجوم ومآذن مضيئة وسلاسل أضواء بينها. */
        private void drawMakkah(Canvas cv, float w, float h) {
            sky(cv, w, h, 0xFF050A1E, 0xFF0B1D3A, 0xFF14304F);
            stars(cv, w, h, 0xD9FFFFFF);
            crescent(cv, w * 0.8f, h * 0.16f, w * 0.055f, 0xFFFFE9A8);
            int sil = 0xFF0A1428;
            float base = h * 0.9f;
            paint.setColor(sil);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            cv.drawRect(w * 0.18f, base - h * 0.16f, w * 0.82f, base, paint);
            dome(cv, w * 0.5f, base - h * 0.14f, w * 0.15f, h * 0.2f, sil);
            float mLeft = w * 0.13f;
            float mRight = w * 0.87f;
            minaret(cv, mLeft, base, h * 0.58f, w * 0.05f, sil);
            minaret(cv, mRight, base, h * 0.58f, w * 0.05f, sil);
            minaret(cv, w * 0.5f, base - h * 0.05f, h * 0.34f, w * 0.04f, sil);
            // أضواء الشرفة.
            bulb(cv, mLeft, base - h * 0.58f + h * 0.16f, w * 0.055f, 0xFFFFD166);
            bulb(cv, mRight, base - h * 0.58f + h * 0.16f, w * 0.055f, 0xFFFFD166);
            // سلاسل أضواء متهدّلة بين المئذنتين.
            lightString(cv, mLeft, base - h * 0.44f, w * 0.5f, base - h * 0.3f, h * 0.07f);
            lightString(cv, w * 0.5f, base - h * 0.3f, mRight, base - h * 0.44f, h * 0.07f);
            // نوافذ مضيئة.
            paint.setColor(0xFFFFC95C);
            for (int i = 0; i < 7; i++) {
                float nx = w * (0.24f + i * 0.085f);
                cv.drawRoundRect(nx, base - h * 0.09f, nx + w * 0.028f, base - h * 0.045f,
                        w * 0.012f, w * 0.012f, paint);
            }
            ground(cv, w, h, base, 0xFF050B18);
        }

        private void bulb(Canvas cv, float cx, float cy, float halfW, int color) {
            glow(cv, cx, cy, halfW * 1.6f, color, 0x00FFFFFF);
            circle(cv, cx, cy, Math.max(3f, halfW * 0.22f), 0xFFFFF3C4);
        }

        private void lightString(Canvas cv, float x0, float y0, float x1, float y1, float sag) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.STROKE);
            paint.setShader(null);
            paint.setColor(0x99FFFFFF);
            paint.setStrokeWidth(Math.max(1.5f, getWidth() * 0.003f));
            path.reset();
            path.moveTo(x0, y0);
            path.quadTo((x0 + x1) / 2f, Math.max(y0, y1) + sag * 2f, x1, y1);
            cv.drawPath(path, paint);
            int[] cols = {0xFFFFD166, 0xFF7BD3F7, 0xFFFF8FA3, 0xFFB8F169, 0xFFFFC95C};
            int n = 9;
            for (int i = 1; i < n; i++) {
                float t = i / (float) n;
                float bx = (1 - t) * (1 - t) * x0 + 2 * (1 - t) * t * ((x0 + x1) / 2f)
                        + t * t * x1;
                float by = (1 - t) * (1 - t) * y0 + 2 * (1 - t) * t * (Math.max(y0, y1) + sag * 2f)
                        + t * t * y1;
                int c = cols[i % cols.length];
                glow(cv, bx, by, getWidth() * 0.035f, c, 0x00FFFFFF);
                circle(cv, bx, by, Math.max(3f, getWidth() * 0.008f), 0xFFFFF6D5);
            }
            paint.setStyle(Paint.Style.FILL);
        }

        /** ٣) فجر فيروزي: تدرّج الفجر البارد وشمس شاحبة فوق مئذنة وحيدة وقبة. */
        private void drawFajr(Canvas cv, float w, float h) {
            sky(cv, w, h, 0xFF062A3A, 0xFF0E5A6D, 0xFF3FA7A0, 0xFFF2E6B8);
            stars(cv, w, h, 0x99FFFFFF);
            float sunX = w * 0.32f;
            float sunY = h * 0.58f;
            glow(cv, sunX, sunY, w * 0.3f, 0xFFF7E8B0, 0x00F7E8B0);
            circle(cv, sunX, sunY, w * 0.07f, 0xFFFFF3C4);
            int sil = 0xFF08303E;
            float base = h * 0.88f;
            paint.setColor(sil);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            cv.drawRect(w * 0.42f, base - h * 0.09f, w * 0.92f, base, paint);
            dome(cv, w * 0.67f, base - h * 0.07f, w * 0.12f, h * 0.16f, sil);
            minaret(cv, w * 0.38f, base, h * 0.5f, w * 0.05f, sil);
            // طيور بعيدة.
            paint.setStyle(Paint.Style.STROKE);
            paint.setColor(0xCC08303E);
            paint.setStrokeWidth(Math.max(2f, w * 0.004f));
            bird(cv, w * 0.68f, h * 0.24f, w * 0.02f);
            bird(cv, w * 0.76f, h * 0.2f, w * 0.016f);
            bird(cv, w * 0.6f, h * 0.18f, w * 0.014f);
            paint.setStyle(Paint.Style.FILL);
            ground(cv, w, h, base, 0xFF041E28);
        }

        private void bird(Canvas cv, float cx, float cy, float s) {
            path.reset();
            path.moveTo(cx - s, cy);
            path.quadTo(cx - s * 0.4f, cy - s * 0.7f, cx, cy);
            path.quadTo(cx + s * 0.4f, cy - s * 0.7f, cx + s, cy);
            cv.drawPath(path, paint);
        }

        /**
         * ٤) هلال بنفسجي كالصورة المرجعية: سماء بنفسجية عميقة، نجوم خفيفة،
         * هلال ذهبي كبير مائل مع توهّج، مئذنتان رفيعتان طويلتان بهلالين صغيرين،
         * قبة مركزية كبيرة مدببة بهلال، وأربع نوافذ خردلية على القاعدة.
         */
        private void drawCrescentScene(Canvas cv, float w, float h) {
            sky(cv, w, h, 0xFF1E0838, 0xFF3B1470, 0xFF5B21A8, 0xFF6D28C9);
            stars(cv, w, h, 0xCCFFFFFF);
            // توهّج الهلال ثم الهلال نفسه (يُرسَم أولًا حتى لا يغطي المآذن). {}
            glow(cv, w * 0.5f, h * 0.195f, w * 0.36f, 0x55E9D8A6, 0x00E9D8A6);
            crescent(cv, w * 0.5f, h * 0.195f, w * 0.108f, 0xFFE7D8AE);
            int sil = 0xFF160830;
            float base = h * 0.99f;
            float roofY = h * 0.74f;
            // مئذنتان رفيعتان طويلتان من حافة الصورة تقريبًا حتى قرب الهلال.
            tallMinaret(cv, w * 0.085f, base, h * 0.285f, w * 0.013f, sil);
            tallMinaret(cv, w * 0.915f, base, h * 0.285f, w * 0.013f, sil);
            // قاعدة المسجد العريضة المنخفضة.
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(sil);
            cv.drawRect(w * 0.30f, roofY, w * 0.70f, base, paint);
            // القبة المركزية الكبيرة المدببة بهلال.
            dome(cv, w * 0.5f, roofY + h * 0.015f, w * 0.085f, h * 0.185f, sil);
            // أربع نوافذ خردلية مستطيلة مقوّسة القمة على القاعدة.
            paint.setColor(0xFF9A7418);
            for (int i = 0; i < 4; i++) {
                float nx = w * (0.355f + i * 0.082f);
                float nw = w * 0.032f;
                float ny = roofY + h * 0.055f;
                float nh = h * 0.065f;
                path.reset();
                path.moveTo(nx, ny + nh);
                path.lineTo(nx, ny + nw * 0.7f);
                path.quadTo(nx + nw / 2f, ny - nw * 0.45f, nx + nw, ny + nw * 0.7f);
                path.lineTo(nx + nw, ny + nh);
                path.close();
                cv.drawPath(path, paint);
            }
            // الأرضية السفلية السوداء فوق أسفل المبنى.
            ground(cv, w, h, h * 0.905f, 0xFF05020E);
        }

        /**
         * ٥) نهار سماوي كالصورة المرجعية: سماء زرقاء، غيوم مسطحة القاعدة،
         * مئذنة رفيعة يسارًا وقبة وسطية أفتح في الخلفية، وخمسة أعمدة مدببة
         * داكنة في المقدمة أوسطها أفتح وبهلال.
         */
        private void drawDay(Canvas cv, float w, float h) {
            sky(cv, w, h, 0xFF2F83C4, 0xFF5FA8DC, 0xFF9CC8E8);
            // غيوم مسطحة القاعدة بيضاء شبه شفافة.
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.FILL);
            paint.setShader(null);
            paint.setColor(0xE8FFFFFF);
            cloud(cv, w * 0.16f, h * 0.195f, w * 0.052f);
            cloud(cv, w * 0.68f, h * 0.135f, w * 0.04f);
            cloud(cv, w * 0.47f, h * 0.325f, w * 0.03f);
            int back = 0xFF1B5E99;
            int dark = 0xFF0B3557;
            float base = h * 0.99f;
            // الخلفية الأفتح: مئذنة رفيعة يسارًا وقبة وسطية بهلال (تُرسَم قبل الأعمدة).
            tallMinaret(cv, w * 0.075f, h * 0.75f, h * 0.285f, w * 0.011f, back);
            dome(cv, w * 0.47f, h * 0.675f, w * 0.068f, h * 0.125f, back);
            // خمسة أعمدة مدببة داكنة في المقدمة (الأوسط أفتح أدناه).
            float[] centers = {0.07f, 0.28f, 0.47f, 0.66f, 0.85f};
            for (int i = 0; i < centers.length; i++) {
                if (i == 2) continue;
                pointedPillar(cv, w * centers[i], base, w * 0.075f, h * 0.595f, dark);
            }
            pointedPillar(cv, w * 0.47f, base, w * 0.075f, h * 0.595f, back);
            crescent(cv, w * 0.47f, h * 0.53f, w * 0.011f, back);
            if (false) { paint.setColor(back);
            paint.setStyle(Paint.Style.FILL);
            int arches = 5;
            float aw = w / arches;
            float archBase = base;
            float archTop = h * 0.62f;
            for (int i = 0; i < arches; i++) {
                float x0 = i * aw + aw * 0.12f;
                float x1 = (i + 1) * aw - aw * 0.12f;
                float cx = (x0 + x1) / 2f;
                float apex = archTop - h * 0.06f;
                path.reset();
                path.moveTo(x0, archBase);
                path.lineTo(x0, archTop + h * 0.05f);
                path.quadTo(x0 + (cx - x0) * 0.4f, apex + h * 0.03f, cx, apex);
                path.quadTo(x1 - (x1 - cx) * 0.4f, apex + h * 0.03f, x1, archTop + h * 0.05f);
                path.lineTo(x1, archBase);
                path.close();
                cv.drawPath(path, paint);
            }
            } // نهاية كتلة الأقواس القديمة المعطّلة.
            // شريط سفلي داكن جدًا.
            ground(cv, w, h, h * 0.975f, 0xFF071E33);
        }

        /** غيمة مسطحة القاعدة: ثلاث دوائر متقاربة فوق قاعدة مستقيمة. */
        private void cloud(Canvas cv, float cx, float cy, float r) {
            cv.drawCircle(cx, cy, r * 0.55f, paint);
            cv.drawCircle(cx - r * 0.62f, cy + r * 0.08f, r * 0.4f, paint);
            cv.drawCircle(cx + r * 0.62f, cy + r * 0.08f, r * 0.42f, paint);
            cv.drawCircle(cx + r * 0.15f, cy - r * 0.25f, r * 0.42f, paint);
            cv.drawRect(cx - r * 1.05f, cy + r * 0.05f, cx + r * 1.05f, cy + r * 0.48f, paint);
        }

        private void palm(Canvas cv, float x, float baseY, float height, int color) {
            paint.setXfermode(null);
            paint.setStyle(Paint.Style.STROKE);
            paint.setShader(null);
            paint.setColor(color);
            paint.setStrokeWidth(Math.max(3f, getWidth() * 0.012f));
            path.reset();
            path.moveTo(x, baseY);
            path.quadTo(x + height * 0.08f, baseY - height * 0.6f, x + height * 0.16f, baseY - height);
            cv.drawPath(path, paint);
            float tx = x + height * 0.16f;
            float ty = baseY - height;
            paint.setStrokeWidth(Math.max(2f, getWidth() * 0.007f));
            for (int i = 0; i < 6; i++) {
                double ang = Math.PI * (0.08 + i * 0.16);
                float ex = tx + (float) Math.cos(ang) * height * 0.34f;
                float ey = ty + (float) Math.sin(ang) * height * 0.16f - height * 0.1f;
                path.reset();
                path.moveTo(tx, ty);
                path.quadTo(tx + (ex - tx) * 0.5f, ey - height * 0.12f, ex, ey + height * 0.1f);
                cv.drawPath(path, paint);
            }
            paint.setStyle(Paint.Style.FILL);
        }
    }

    // ------------------------------------------------- توهّج نابض خفيف فوق المشهد

    private static final class PulseGlow extends View {
        int style = STYLE_SUNSET;
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private ValueAnimator animator;
        private float phase;

        PulseGlow(Context c) {
            super(c);
        }

        @Override
        protected void onAttachedToWindow() {
            super.onAttachedToWindow();
            animator = ValueAnimator.ofFloat(0f, 1f);
            animator.setDuration(2600);
            animator.setRepeatCount(ValueAnimator.INFINITE);
            animator.setRepeatMode(ValueAnimator.REVERSE);
            animator.addUpdateListener(new ValueAnimator.AnimatorUpdateListener() {
                @Override
                public void onAnimationUpdate(ValueAnimator a) {
                    phase = (Float) a.getAnimatedValue();
                    invalidate();
                }
            });
            animator.start();
        }

        @Override
        protected void onDetachedFromWindow() {
            if (animator != null) {
                animator.cancel();
                animator = null;
            }
            super.onDetachedFromWindow();
        }

        @Override
        protected void onDraw(Canvas cv) {
            float w = getWidth();
            float h = getHeight();
            if (w <= 0 || h <= 0) return;
            int inner;
            switch (style) {
                case STYLE_MAKKAH: inner = 0xFFFFD166; break;
                case STYLE_FAJR: inner = 0xFF7FE0D4; break;
                case STYLE_CRESCENT: inner = 0xFFC77DFF; break;
                case STYLE_DAY: inner = 0xFFFFFFFF; break;
                default: inner = 0xFFF7B733; break;
            }
            int alpha = (int) (26 + phase * 40);
            paint.setShader(new RadialGradient(w * 0.5f, h * 0.42f, w * 0.75f,
                    (inner & 0x00FFFFFF) | (alpha << 24), inner & 0x00FFFFFF,
                    Shader.TileMode.CLAMP));
            paint.setStyle(Paint.Style.FILL);
            cv.drawRect(0, 0, w, h, paint);
            paint.setShader(null);
        }
    }
}
