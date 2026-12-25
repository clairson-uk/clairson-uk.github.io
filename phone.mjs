// The plain app on a real Android system: everything the phone does, on a plain page. The page is served by this machine.
import { exec, execSync, spawn } from 'node:child_process';
import fs from 'node:fs';
const OUT = process.argv[2] || 'out', PKG = 'test.phone.app', ME = PKG + '/.MainActivity'; fs.mkdirSync(OUT, { recursive: true });
let dead = false, miss = 0; const nap = ms => new Promise(r => setTimeout(r, ms));
setInterval(() => { if (dead) return; exec('adb get-state', { timeout: 8000 }, (e, o) => { miss = /device/.test(String(o)) ? 0 : miss + 1; if (miss > 2) dead = true; }); }, 6000);
const zz = async ms => { await nap(ms); if (dead) throw new Error('the test phone itself stopped'); };
const sh = (c, t = 40000) => { try { return execSync(c, { timeout: t, stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 5e7 }).toString(); } catch (e) { return String((e.stdout || '') + (e.stderr || '')); } };
const adb = (c, t) => sh('adb shell ' + JSON.stringify(c), t);
let good = 0, bad = 0; const lines = [], say = x => { console.log(x); lines.push(x); fs.writeFileSync(OUT + '/android.txt', lines.join('\n') + '\n'); };
const ok = (n, c, x = '') => { c ? good++ : bad++; say((c ? '  ok   ' : '  FAIL ') + n + (c ? '' : '  ' + JSON.stringify(x === undefined ? 'nothing' : x).slice(0, 500))); return c; };
const shot = n => sh(`adb exec-out screencap -p > ${OUT}/${n}.png`);
const start = (p = PKG) => adb(`am start -W -n ${p}/${PKG}.MainActivity`);
const icon = () => adb(`am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n ${ME}`); // what a tap on the icon does
const top = () => (adb('dumpsys activity activities').match(/(?:topResumedActivity|mResumedActivity|ResumedActivity)[=:].*/g) || []).join(' ');
const until = async (f, secs = 25) => { const end = Date.now() + secs * 1000; let v; do { v = await f(); if (v) return v; await zz(600); } while (Date.now() < end); return v; };
const front = async () => { if (!top().includes(ME)) { start(); await until(() => top().includes(ME), 20); await zz(1200); } return top().includes(ME); };
const home = async () => { adb('input keyevent 3'); await until(() => /[Ll]auncher/.test(top()), 20); await zz(700); };
const notes = () => { const s = adb('dumpsys notification --noredact'), a = s.split('Notification List:')[1] || '', b = a.split(/\n  (?=m[A-Z]|Ranking|[A-Z][a-z]+ [a-z]+:|\n)/)[0]; return [...b.matchAll(/android\.(?:title|text)=(?:String|CharSequence)? ?\(?(.*?)\)?$/gm)].map(m => m[1]).join(' | '); };
let ws, id = 0, P = {};
const cdp = (method, params = {}) => new Promise((r, j) => { const k = ++id; P[k] = d => d.error ? j(new Error(d.error.message)) : r(d.result); try { ws.send(JSON.stringify({ id: k, method, params })); } catch (e) { delete P[k]; return j(e); } setTimeout(() => { if (P[k]) { delete P[k]; j(new Error('timeout ' + method)); } }, 20000); });
async function page(p = PKG) {
  for (let i = 0; i < 40; i++) {
    const pid = adb(`pidof ${p}`).trim().split(' ')[0];
    if (pid) { sh('adb forward --remove-all'); sh(`adb forward tcp:9222 localabstract:webview_devtools_remote_${pid}`); try { const L = await (await fetch('http://127.0.0.1:9222/json')).json(), g = L.find(x => x.type === 'page' && x.webSocketDebuggerUrl && !/about:blank/.test(x.url)); if (g) { ws = new WebSocket(g.webSocketDebuggerUrl); await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; setTimeout(j, 6000); }); ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id && P[d.id]) { P[d.id](d); delete P[d.id]; } }; await cdp('Runtime.enable'); return true; } } catch { /* not yet */ } }
    await zz(700);
  }
  throw new Error('no page to talk to');
}
const ev = async e => { try { const r = await cdp('Runtime.evaluate', { expression: e, awaitPromise: true, returnByValue: true, userGesture: true }); return r.exceptionDetails ? { err: (r.exceptionDetails.exception?.description || r.exceptionDetails.text).slice(0, 300) } : r.result.value; } catch (e) { return { err: String(e.message) }; } };
const ready = async () => { if ((await ev("/one update first/.test(document.body.innerText)")) === true) return true; const r = await until(async () => (await ev("document.readyState==='complete'&&!document.getElementById('cover')&&!!document.getElementById('job')")) === true, 30); return r; };
const press = i => ev(`void document.getElementById('${i}').click()`), said = () => ev("document.getElementById('s').textContent"), tells = (t, s = 12) => until(async () => { const x = await said(), y = await ev("(document.getElementById('phtoast')||{style:{}}).style.opacity==='1'&&document.getElementById('phtoast').textContent"); return (typeof x === 'string' && x.includes(t)) || (typeof y === 'string' && y.includes(t)); }, s);
// where the page starts on the glass: under the clock bar on some phones, at the very top on others. A finger has to land where the button really is.
const barTop = () => { const m = adb('dumpsys window').match(/statusBars[^\n]*?frame=\[0,0\]\[\d+,(\d+)\]/); return m ? +m[1] : 0; };
const pageTop = async () => { const h = +(adb('wm size').match(/x(\d+)\s*$/m) || [])[1] || 0, seen = await ev('Math.round(innerHeight*devicePixelRatio)'); return h - seen > 4 ? barTop() : 0; };
const open = async () => `page ${(await ev("!!document.getElementById('phv')")) === true ? 1 : 0}, sheet ${(await ev("!!document.getElementById('phs')")) === true ? 1 : 0}, keyboard ${/mInputShown=true/.test(adb('dumpsys input_method')) ? 1 : 0}`;
const away = async s => { await until(async () => { if (top().includes(ME)) return true; adb('input keyevent 4'); await zz(900); return false; }, s || 25); await front(); await zz(500); };
async function film(name, sheet, go, back) {
  let r = '';
  for (let n = 0; n < 2; n++) {
    adb('rm -f /sdcard/v.mp4'); await back?.(); await home(); await zz(1500);
    const rec = spawn('adb', ['shell', 'screenrecord', '--time-limit', '12', '--bit-rate', '16000000', '/sdcard/v.mp4']), over = new Promise(x => { rec.on('exit', x); rec.on('error', x); }); await zz(2500); go(); await Promise.race([over, zz(30000)]); await zz(1000);
    sh(`adb pull /sdcard/v.mp4 ${OUT}/v.mp4`); r = sh(`python3 white.py ${OUT}/v.mp4 ${JSON.stringify(name)} ${OUT}/${sheet}.jpg ${back ? 'back' : ''}`).split('\n').filter(l => l.startsWith('RESULT') || /Error/.test(l)).join(' ');
    if (r && !/NOT SEEN|Error/.test(r)) break;
  }
  say(r); const g = k => +(r.match(new RegExp(k + ' ([\\d.]+)%')) || [])[1];
  if (back) return ok(name + ': never white', g('frame between') <= Math.max(g('home screen is'), g('come back to')) + 4, r);
  ok(name + ': never white', g('home screen is') < 60 && g('frame of all') <= g('home screen is') + 4 && g('app is up') < 6, r);
}
const T0 = Date.now(), part = async (n, f) => { say('\n' + n + '  (' + Math.round((Date.now() - T0) / 6e4) + ' min in)'); if (dead) return say('  NOT CHECKED: the test phone itself stopped'); try { await f(); } catch (e) { if (dead) say('  NOT CHECKED further: the test phone itself stopped'); else ok(n + ' ran to the end', false, String(e.message || e)); } };
const dark = on => adb(`cmd uimode night ${on ? 'yes' : 'no'}`), API = +adb('getprop ro.build.version.sdk').trim();
await until(() => /[Ll]auncher/.test(top()), 60); await zz(20000);
say('Android ' + adb('getprop ro.build.version.release').trim() + ' (' + API + '), web view ' + (adb('dumpsys webviewupdate').match(/Current WebView package.*/) || [''])[0] + ', glass ' + adb('wm size').trim());

await part('Opening and coming back, filmed', async () => {
  const cold = async () => adb(`am force-stop ${PKG}`);
  dark(false); adb(`pm clear ${PKG}`); await film('warming up', 'w0', start); await cold(); await film('light phone, from cold', 'cold-light', icon); await cold(); await film('light phone, from cold again', 'cold-light2', icon);
  dark(true); await zz(3000); await cold(); await film('dark phone, from cold', 'cold-dark', icon);
  const open = async () => { start(); await page(); await ready(); await zz(1500); };
  await film('dark phone, coming back', 'back-dark', icon, open); await film('dark phone, coming back after the phone closed it to save memory', 'killed-dark', icon, async () => { await open(); await home(); adb('am kill ' + PKG); await zz(1500); });
  const gone = async () => { await open(); await home(); const r = adb("ps -A -o PID,NAME | grep -E 'webview.*sandboxed|sandboxed_process'").trim(); const p = r.split('\n').map(l => l.trim().split(/\s+/)[0]).filter(Boolean); say('  page process: ' + r.replace(/\n/g, ' ; ').slice(0, 200)); if (p.length) adb('kill -9 ' + p.join(' ')); await zz(3000); };
  await film('dark phone, coming back after the page was thrown away', 'thrown-dark', icon, gone); await page(); ok('the page thrown away: it comes back by itself', await ready(), await said()); shot('thrown');
  dark(false); await zz(3000); await film('light phone, coming back', 'back-light', icon, open); await film('light phone, coming back after the page was thrown away', 'thrown-light', icon, gone); await page(); ok('and again on a light phone', await ready(), await said());
});
const OLD = +(adb('dumpsys webviewupdate').match(/Current WebView package[^,]*, (\d+)|\((?:[\w.]+), (\d+)/) || []).slice(1).find(Boolean) || 999;
if (OLD < 111) {
  await part('A web viewer from years ago (' + OLD + ')', async () => {
    adb(`am force-stop ${PKG}`); start(); await page(); await zz(1500); shot('update'); const x = await ev('document.body.innerText'); say('  ' + x.replace(/\n+/g, ' / ')); ok('it says which update to get, instead of half working', /one update first/.test(x) && /Play Store/.test(x), x); await ev("void document.getElementById('again').click()"); ok('its button opens the store or the browser', await until(() => !top().includes(ME) && top(), 12), top()); adb('input keyevent 4'); await zz(2500); const c = adb('logcat -d -b crash'); ok('nothing crashed', !/FATAL EXCEPTION/.test(c), c.slice(-800));
  });
  say('\n' + good + ' passed, ' + bad + ' failed'); sh('rm -f ' + OUT + '/v.mp4'); process.exit(0);
}
await part('Inside', async () => {
  adb(`am force-stop ${PKG}`); const t = Date.now(); start(); await page(); ok('the page opens in the app', await ready()); say('  from the tap to a ready page: ' + (Date.now() - t) + ' ms on this test phone'); await press('inf'); await zz(400); const s = String(await said()); say('  ' + s); shot('page'); ok('it knows it is in an app', s.includes('app true'), s); const m = s.match(/^size (\d+)x(\d+) of (\d+)x(\d+) top (\d+)/) || []; ok('it fills the glass, or stops neatly at the clock and the bottom bar', +m[1] === +m[3] && (Math.abs(m[2] - m[4]) < 3 ? API < 30 || +m[5] > 0 : m[4] - m[2] < 100), s);
});
await part('Pictures, videos, sharing, calendar', async () => {
  await press('pic'); if (API < 29) { await zz(2500); shot('photo-ask'); adb('input keyevent 61'); adb(`pm grant ${PKG} android.permission.WRITE_EXTERNAL_STORAGE`); await away(6); await press('pic'); } ok('a picture saves to photos', await tells('Picture saved to your phone', 20), await said()); shot('saved'); ok('it really is in the phone\'s photos', /test/.test(adb("content query --uri content://media/external/images/media --projection _display_name:_size")), adb("content query --uri content://media/external/images/media --projection _display_name:_size"));
  await zz(4000); await press('vid'); ok('a video saves too', await tells('Video saved to your phone', 25), await said()); const v = adb("content query --uri content://media/external/video/media --projection _display_name:_size"); ok('and every byte of it', v.includes('_size=' + fs.statSync('site/clip.mp4').size), v);
  await zz(3500); await press('shr'); ok('the share screen opens', await until(() => /[Cc]hooser|Sharesheet|ResolverActivity/.test(top()), 20), top()); await zz(1500); shot('share'); await away(); ok('closing it brings them back', await tells('share: AbortError', 8), await said()); await press('inf'); ok('and the next tap counts', await tells('size ', 5));
  await press('cal'); await zz(5000); const c = top(); shot('calendar'); ok('Add to calendar opens a calendar, or says there is none', !c.includes(ME) || await tells('calendar', 3), [c, await said()]); say('  it went to: ' + c.slice(0, 140)); await away();
});
await part('Printer, PDF, a page to read', async () => {
  await press('prt'); ok('the printer screen opens', await until(() => /printspooler|PrintActivity/i.test(top()), 30), top()); await zz(4000); shot('print'); await away();
  await press('rd'); await zz(1200); shot('reader'); ok('a page to read shows inside the app', await ev("!!document.getElementById('phv')")); await ev("void document.querySelector('#phv .phsh').click()"); ok('Share makes a PDF and opens the share screen', await until(() => /[Cc]hooser|Sharesheet|ResolverActivity/.test(top()), 30), [top(), await said()]); await zz(2000); shot('reader-share'); const f = adb(`run-as ${PKG} ls -l cache/out`); say('  ' + f.trim().replace(/\n/g, ' ; ').slice(0, 300)); sh(`adb exec-out run-as ${PKG} cat cache/out/A-page-to-read.pdf > ${OUT}/page.pdf`); ok('it is a real PDF', fs.existsSync(OUT + '/page.pdf') && fs.readFileSync(OUT + '/page.pdf').subarray(0, 4).toString() === '%PDF', f); await away(); await zz(500);
  say('  ' + adb('logcat -d').split('\n').filter(l => /pdf go/.test(l)).map(l => l.slice(-60).trim()).join(' ; ')); await until(() => top().includes(ME), 8); await zz(1200); // one press only: a second one here used to be counted against the app
  const was = await open(); say('  before back: ' + was); if (!/page 1/.test(was)) { await press('rd'); await zz(1500); say('  opened again: ' + await open()); }
  adb('input keyevent 4'); ok('the phone\'s back button closes the page, not the app', await until(async () => (await ev("!document.getElementById('phv')")) === true, 12) && top().includes(ME), top());
});
await part('Back, typing, turning, links', async () => {
  await front(); await page(); await ev("document.getElementById('inp').scrollIntoView({block:'center'})"); const r = await ev("(()=>{const r=document.getElementById('inp').getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2,devicePixelRatio]})()"); const off = await pageTop(); say('  the page starts ' + off + ' dots down'); adb(`input tap ${Math.round(r[0] * r[2])} ${Math.round(r[1] * r[2]) + off}`); const k = await until(() => /mInputShown=true|mImeWindowVis=0x3/.test(adb('dumpsys input_method')), 12); await zz(1200); adb('input text hello'); await zz(1200); shot('keyboard'); const b = await ev("(()=>{const r=document.getElementById('inp').getBoundingClientRect(),v=visualViewport;return {v:document.getElementById('inp').value,bottom:r.bottom,see:v.height+v.offsetTop,h:innerHeight}})()"); ok('typing works and the box stays above the keyboard', k && b.v === 'hello' && b.bottom <= b.see + 1, [k, b]);
  adb('input keyevent 4'); await until(() => !/mInputShown=true/.test(adb('dumpsys input_method')), 8); ok('back closes the keyboard first', top().includes(ME), top());
  adb('settings put system accelerometer_rotation 0'); adb('settings put system user_rotation 1'); await zz(3500); await press('inf'); await zz(500); shot('sideways'); const s = String(await said()); say('  sideways ' + s); ok('turned: same page, same words', (await ev("document.getElementById('inp').value")) === 'hello' && /^size (\d+)x(\d+)/.test(s) && +s.match(/size (\d+)/)[1] > +s.match(/x(\d+)/)[1], s); adb('settings put system user_rotation 0'); await zz(2500);
  await press('pay'); ok('a paying page is stopped, and it says so', await tells("aren't sold in the app", 8) && top().includes(ME), await said()); shot('pay'); await zz(4000);
  for (const [i, n] of [['buy', 'a buying link in a new window'], ['bfr', "a buying link our script can't see"]]) { await press(i); const told = await tells("aren't sold in the app", 8); await zz(4500); shot(i); ok(n + ' is stopped', top().includes(ME), top()); ok('and it says so', told); if (!top().includes(ME)) { await front(); await page(); } }
  await press('lve'); ok('leaving a plan opens in the browser', await until(() => !top().includes(ME) && top(), 12), top()); await zz(2500); shot('leave'); for (let i = 0; i < 4 && !top().includes(ME); i++) { adb('input keyevent 4'); await zz(1500); } ok('the back button brings them back to the app', top().includes(ME), top()); await front(); await page(); ok('and they are where they left it', (await ev("document.getElementById('inp').value")) === 'hello');
  await press('oth'); ok('another page of the site opens in the browser', await until(() => !top().includes(ME) && top(), 12), top()); await zz(1500); shot('other'); await front(); await page(); ok('and the app is where they left it', (await ev("document.getElementById('inp').value")) === 'hello'); await press('out'); ok('a new-window link opens in the browser', await until(() => !top().includes(ME) && top(), 12), top()); await front(); await page();
  await press('mail'); await zz(2500); ok('email opens, or says there is no email app', !top().includes(ME) || await tells('no email app', 3), top()); adb('am force-stop com.google.android.gm'); await front(); await page(); await zz(3000);
  // stepping out lands on the home screen, or on the app they came from
  let now = await open(); say('  before back: ' + now); if (/keyboard 1/.test(now)) { adb('input keyevent 4'); await zz(1500); now = await open(); say('  after the keyboard went: ' + now); ok('nothing is left open', !/ 1/.test(now), now); }
  adb('input keyevent 4'); ok('back with nothing open steps out of the app', await until(() => top() && !top().includes(ME), 10), top()); icon(); await until(() => top().includes(ME), 10); await page(); ok('and it is still where they left it', (await ev("document.getElementById('inp').value")) === 'hello');
  await ev("navigator.clipboard.writeText('copied words').then(()=>0,e=>String(e))"); await press('cop'); ok('copying works', await tells('copied', 6), await said());
});
await part('A ping when the job finishes', async () => {
  await press('job'); ok('it offers a ping in the app\'s own words', await until(async () => (await ev("!!document.querySelector('#phs .y')")) === true, 12)); shot('ping'); await ev("void document.querySelector('#phs .y').click()"); await zz(2500); shot('ping-ask'); if (API >= 33) ok('then the phone asks', /[Pp]ermission/.test(top()), top()); adb(`pm grant ${PKG} android.permission.POST_NOTIFICATIONS`); await away(6); await tells('job done', 25);
  ok('no ping while they are looking', !/has finished/.test(notes()), notes());
  for (const n of ['once', 'twice', 'three times']) { await front(); await page(); await press('job'); await zz(800); await home(); await zz(2500); if (n === 'once') { ok('closed: the phone shows the job is running', /is working/.test(notes()), notes()); } const t = Date.now(), d = await until(() => /has finished/.test(notes()), 40); say('  ping ' + Math.round((Date.now() - t) / 1000) + ' seconds later'); ok('closed: the ping comes when it is done, ' + n, d, notes()); if (n === 'once') { adb('cmd statusbar expand-notifications'); await zz(2000); shot('pinged'); adb('cmd statusbar collapse'); await zz(800); } }
  await front(); await page(); ok('back in the app, the answer is there', await tells('job done', 8), await said()); ok('and the ping has gone', !/has finished/.test(notes()), notes());
  await press('lng'); await zz(800); await home(); const t = Date.now(), d = await until(() => /has finished/.test(notes()), 150); say('  a 100 second job: ping after ' + Math.round((Date.now() - t) / 1000) + ' seconds'); ok('a long job gets its ping too', d, notes()); await front(); await page();
  adb(`pm grant ${PKG} android.permission.CAMERA`); await press('cam'); ok('the camera can be used when allowed', await tells('camera on', 12), await said());
});
await part('Signing out on a phone two people use', async () => {
  const who = () => ev("(document.getElementById('who')||{}).textContent"), says = (t, s = 12) => until(async () => (await who()) === t, s), box = () => adb(`run-as ${PKG} ls cache/out`).trim(), again = async () => { adb(`am force-stop ${PKG}`); await zz(800); start(); await page(); await ready(); await zz(500); };
  await front(); await page(); await press('ann'); ok('Ann signs in', await says('hello Ann'), await who()); await ready(); await press('shr'); await until(() => /[Cc]hooser|Sharesheet|ResolverActivity/.test(top()), 20); await zz(1200); await away(); ok('a picture of hers waits for the share screen', /look/.test(box()), box());
  await press('job'); await zz(1500); await press('lv-go'); ok('Ann signs out with a job still running', await says('nobody is signed in'), await who()); ok('her files have gone from the app', !box() || /No such/.test(box()), box()); await home(); await zz(3000); ok('the phone no longer says a job is running', !/is working/.test(notes()), notes()); await zz(24000); ok('and no ping comes for her job', !/has finished|needs you|didn/.test(notes()), notes());
  await again(); ok('closed and opened again: nobody', (await who()) === 'nobody is signed in', await who());
  for (const [b, n] of [['old', 'without our fix'], ['lv-go', 'with it']]) { await press('ann'); await says('hello Ann'); await ready(); await zz(14000); await press(b); await zz(500); await again(); const w = await who(); say('  the app closed half a second after signing out, ' + n + ': ' + w); if (b === 'old') { if (w !== 'nobody is signed in') { await press('old'); await says('nobody is signed in'); await zz(14000); } } else ok('closed half a second after signing out: still nobody', w === 'nobody is signed in', w); }
  await again(); ok('and once more', (await who()) === 'nobody is signed in', await who()); shot('left');
  await press('bob'); ok('Bob signs in on the same phone', await says('hello Bob'), await who()); await zz(14000); await again(); ok('and he stays signed in', (await who()) === 'hello Bob', await who()); await ready(); await press('lv-go'); await says('nobody is signed in'); await zz(1000); await press('ann'); await says('hello Ann'); await zz(14000); await again(); ok('Ann can come back, and stays', (await who()) === 'hello Ann', await who()); await press('lv-go'); await says('nobody is signed in');
});
await part('Big words', async () => {
  adb('settings put system font_scale 1.3'); await zz(5000); await front(); await page(); await ready(); await press('inf'); await zz(600); const s = String(await said()); say('  ' + s); shot('bigtext'); const m = s.match(/^size (\d+)x.* wide (\d+)/) || []; ok('nothing hangs off the side with bigger words', +m[2] <= +m[1], s); adb('settings put system font_scale 1.0'); await zz(3000);
});
await part('No internet', async () => {
  adb(`am force-stop ${PKG}`); adb(`pm clear ${PKG}`); sh('sudo pkill -f site/server.py'); await zz(1500); await film('no internet, very first opening', 'offline', icon); await page(); await zz(800); shot('offline'); ok('our own screen, not the phone\'s error page', /No internet here/.test(await ev('document.body.textContent')), await ev('location.href'));
  sh('sudo -b nohup $(which python3) site/server.py /tmp/cert /tmp/server.log >/dev/null 2>&1'); let up = false; for (let i = 0; i < 20 && !up; i++) { await zz(2000); try { await page(); up = (await ev("!!document.getElementById('job')")) === true; } catch { /* moving */ } } ok('it opens by itself when the internet is back', up, await ev('location.href'));
});
await part('The store version, shrunk the way customers get it', async () => {
  const S = PKG + '.trial'; adb('logcat -c'); adb(`am force-stop ${PKG}`); start(S); await zz(9000); shot('shrunk'); ok('it opens and stays open', top().includes(S), top()); const size = adb('wm size').match(/(\d+)x(\d+)/), dump = () => { adb('uiautomator dump /sdcard/u.xml'); return adb('cat /sdcard/u.xml'); };
  const tap = async w => { for (let n = 0; n < 3; n++) { const x = dump(), m = x.match(new RegExp('(?:text|content-desc)="' + w + '"[^>]*?bounds="\\[(\\d+),(\\d+)\\]\\[(\\d+),(\\d+)\\]"')); if (m) { adb(`input tap ${(+m[1] + +m[3]) / 2 | 0} ${(+m[2] + +m[4]) / 2 | 0}`); return true; } await zz(1500); } return false; };
  ok('a real finger saves a picture', await tap('Save picture') && await until(() => /Picture saved/.test(dump()), 20)); shot('shrunk-saved'); await zz(3000); ok('a real finger opens a page to read', await tap('Read a page') && await until(() => /A page to read first/.test(dump()), 12)); ok('its Share makes the PDF', await tap('Share') && await until(() => /[Cc]hooser|Sharesheet|ResolverActivity/.test(top()), 30), top()); shot('shrunk-share');
  const c = adb('logcat -d -b crash'); ok('nothing crashed', !/FATAL EXCEPTION/.test(c), c.slice(-800));
});
say('\n' + good + ' passed, ' + bad + ' failed'); sh('rm -f ' + OUT + '/v.mp4'); process.exit(0);
