package android.print;
import android.os.CancellationSignal;
import android.os.ParcelFileDescriptor;
import java.io.File;
import java.io.IOException;
public final class PagesToPdf {
    public interface Done {
        void made(boolean ok);
    }
    private PagesToPdf() {}
    public static void write(final PrintDocumentAdapter pages, final PrintAttributes sheet, final File file, final Done done) {
        pages.onLayout(
            null,
            sheet,
            new CancellationSignal(),
            new PrintDocumentAdapter.LayoutResultCallback() {
                @Override
                public void onLayoutFinished(PrintDocumentInfo info, boolean changed) {
                    save(pages, file, done);
                }
                @Override
                public void onLayoutFailed(CharSequence error) {
                    done.made(false);
                }
            },
            null
        );
    }
    private static void save(PrintDocumentAdapter pages, File file, final Done done) {
        final ParcelFileDescriptor out;
        try {
            out = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_WRITE | ParcelFileDescriptor.MODE_CREATE | ParcelFileDescriptor.MODE_TRUNCATE);
        } catch (IOException e) {
            done.made(false);
            return;
        }
        pages.onWrite(
            new PageRange[] { PageRange.ALL_PAGES },
            out,
            new CancellationSignal(),
            new PrintDocumentAdapter.WriteResultCallback() {
                @Override
                public void onWriteFinished(PageRange[] written) {
                    shut(out);
                    done.made(written != null && written.length > 0);
                }
                @Override
                public void onWriteFailed(CharSequence error) {
                    shut(out);
                    done.made(false);
                }
            }
        );
    }
    private static void shut(ParcelFileDescriptor f) {
        try {
            f.close();
        } catch (IOException e) {
        }
    }
}
