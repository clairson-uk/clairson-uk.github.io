package test.phone.app;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.Build;
import android.os.IBinder;
import com.getcapacitor.Logger;
public class WorkService extends Service {
    private static WorkService here;
    private static boolean wanted;
    static void start(Context c, String job) {
        wanted = true;
        try {
            c.startForegroundService(new Intent(c, WorkService.class).putExtra("job", job));
        } catch (RuntimeException e) {
            Logger.warn("The phone wouldn't keep the job going: " + e.getMessage());
        }
    }
    static void stop(Context c) {
        wanted = false;
        if (here != null) here.stopSelf();
    }
    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String job = intent == null || intent.getStringExtra("job") == null ? "Your job" : intent.getStringExtra("job");
        if (Build.VERSION.SDK_INT >= 34) startForeground(Notes.WORKING, Notes.working(this, job), ServiceInfo.FOREGROUND_SERVICE_TYPE_SHORT_SERVICE);
        else startForeground(Notes.WORKING, Notes.working(this, job));
        here = this;
        if (!wanted) stopSelf();
        return START_NOT_STICKY;
    }
    @Override
    public void onTimeout(int startId) {
        stopSelf();
    }
    @Override
    public void onDestroy() {
        here = null;
        super.onDestroy();
    }
    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
