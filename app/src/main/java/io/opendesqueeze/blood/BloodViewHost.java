package io.opendesqueeze.blood;

import android.app.Activity;
import android.content.Context;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import io.opendesqueeze.R;

import java.lang.ref.WeakReference;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;

/** Thin host; the actual layout/interaction code lives in the shared Blood package.
 * Reflection keeps the released Java compatibility build independent of the optional UI SDK.
 */
public final class BloodViewHost implements AutoCloseable {
    public static final String EXTRA_PREVIEW = "io.opendesqueeze.BLOOD_UI_PREVIEW";
    private static final String VIEW_CLASS = "org.bloodlang.ui.BloodView";
    private static WeakReference<BloodViewHost> current = new WeakReference<>(null);
    private final Handler main = new Handler(Looper.getMainLooper());
    private final View view;
    private final Method postEvent;
    private final Callback callback;
    private volatile boolean closed;

    public interface Callback { void command(int kind, byte[] payload); }

    public static boolean isPackaged(Context context) {
        if (Build.VERSION.SDK_INT < 28 || !Arrays.asList(Build.SUPPORTED_ABIS).contains("arm64-v8a")) return false;
        try { Class.forName(VIEW_CLASS, false, context.getClassLoader()); return true; }
        catch (ClassNotFoundException | LinkageError e) { return false; }
    }

    public static BloodViewHost create(Activity activity, Callback callback) throws Exception {
        if (!isPackaged(activity)) throw new IllegalStateException("Blood UI unavailable on this device");
        System.loadLibrary("ods_android");
        Class<?> klass = Class.forName(VIEW_CLASS, true, activity.getClassLoader());
        View view = (View) klass.getConstructor(Context.class).newInstance(activity);
        view.setId(R.id.ods_blood_surface);
        klass.getMethod("setDarkStatusBarIcons", boolean.class).invoke(view, false);
        BloodViewHost host = new BloodViewHost(view, klass.getMethod("postEvent", int.class, byte[].class), callback);
        synchronized (BloodViewHost.class) { current = new WeakReference<>(host); }
        return host;
    }

    private BloodViewHost(View view, Method postEvent, Callback callback) {
        this.view = view; this.postEvent = postEvent; this.callback = callback;
    }

    public View view() { return view; }
    public void selection(String summary) { send(BloodHostProtocol.SELECTION, summary); }
    public void status(String status) { send(BloodHostProtocol.STATUS, status); }
    public void active(boolean value) { send(BloodHostProtocol.ACTIVE, value ? "1" : "0"); }

    private void send(int code, String value) {
        if (closed) return;
        byte[] bytes = value.getBytes(StandardCharsets.UTF_8);
        if (bytes.length > 32768) return;
        try { postEvent.invoke(view, code, bytes); }
        catch (ReflectiveOperationException e) { android.util.Log.w("OpenDeSqueeze", "Blood event not delivered", e); }
    }

    /** Called by our C bridge from Blood's render thread. Dispatch only live, bounded commands. */
    public static boolean dispatch(int kind, byte[] payload) {
        BloodViewHost host;
        synchronized (BloodViewHost.class) { host = current.get(); }
        if (host == null || host.closed || payload == null || payload.length > 160) return false;
        if ((kind == BloodHostProtocol.PICK && payload.length != 0)
                || (kind != BloodHostProtocol.PICK && kind != BloodHostProtocol.EXPORT)) return false;
        byte[] copy = payload.clone();
        return host.main.post(() -> {
            synchronized (BloodViewHost.class) {
                if (host.closed || current.get() != host) return;
            }
            host.callback.command(kind, copy);
        });
    }

    @Override public void close() {
        closed = true;
        synchronized (BloodViewHost.class) {
            if (current.get() == this) current.clear();
        }
    }
}
