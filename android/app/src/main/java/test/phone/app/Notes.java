package test.phone.app;
import android.Manifest;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;
import androidx.core.content.ContextCompat;
final class Notes {
    static final int WORKING = 1, READY = 2;
    private Notes() {}
    static void channels(Context c) {
        NotificationManager m = c.getSystemService(NotificationManager.class);
        if (m == null) return;
        m.createNotificationChannel(new NotificationChannel("ready", "Your job has finished", NotificationManager.IMPORTANCE_DEFAULT));
        m.createNotificationChannel(new NotificationChannel("working", "Your job is working", NotificationManager.IMPORTANCE_LOW));
    }
    private static NotificationCompat.Builder base(Context c, String channel) {
        Intent open = new Intent(c, MainActivity.class).setFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        return new NotificationCompat.Builder(c, channel)
            .setSmallIcon(R.drawable.mark_plain)
            .setColor(ContextCompat.getColor(c, R.color.gold))
            .setContentIntent(PendingIntent.getActivity(c, 0, open, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
    }
    static Notification working(Context c, String job) {
        return base(c, "working").setContentTitle("Your job is working").setContentText(job).setOngoing(true).setProgress(0, 0, true).setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE).build();
    }
    static void done(Context c, String job, boolean ok, boolean wait) {
        if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(c, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return;
        String words = ok ? job + " is ready. Tap to see it." : wait ? job + " is waiting for your yes. Tap to start it." : job + " didn't finish. Tap to see why.";
        Notification n = base(c, "ready").setContentTitle(ok ? "Your job has finished" : "Your job needs you").setContentText(words).setAutoCancel(true).build();
        NotificationManagerCompat.from(c).notify(READY, n);
    }
    static void clear(Context c) {
        NotificationManagerCompat.from(c).cancel(READY);
    }
}
