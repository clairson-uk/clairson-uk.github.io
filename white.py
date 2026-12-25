import sys,av
from PIL import Image,ImageDraw
f,name,sheet=sys.argv[1],sys.argv[2],sys.argv[3] if len(sys.argv)>3 else None
c=av.open(f); st=c.streams.video[0]; L=[]
for fr in c.decode(st):
    im=fr.to_image(); w,h=im.size; q=im.convert('RGB').resize((54,120)); g=q.convert('L').tobytes(); b=q.tobytes(); n=len(g)
    m=im.convert('RGB').crop((int(w*.44),int(h*.46),int(w*.56),int(h*.54))).resize((12,12)).tobytes(); lit=max(m)>150 and max(b[-54*3*30:])<150
    L.append((float(fr.pts*st.time_base)*1000,sum(min(b[3*i:3*i+3])>195 for i in range(n))/n,sum(p<60 for p in g)/n,im.resize((150,int(150*h/w))),lit))
home=next((i for i,x in enumerate(L) if x[2]<.9),None); start=None if home is None else next((i for i in range(home,len(L)) if L[i][2]>.93),None)
if len(sys.argv)>4 and home is not None: # the last time the home screen was showing, then everything after it
    hs=L[home][3].convert('L').resize((30,60)).tobytes(); same=lambda x: sum(abs(m-n) for m,n in zip(hs,x[3].convert('L').resize((30,60)).tobytes()))/1800<6
    start=max((i for i in range(home,len(L)) if same(L[i])),default=home); A=L[start:]; top=max(A,key=lambda x:x[1]); end=A[-1]
    print(f'RESULT {name}: {len(L)} frames, {len(A)} after the tap, the home screen is {100*A[0][1]:.1f}% white, the page they come back to {100*end[1]:.1f}%, the whitest frame between {100*top[1]:.1f}% at {top[0]-A[0][0]:.0f} ms')
elif start is None: print(f'RESULT {name}: NOT SEEN, {len(L)} frames'); raise SystemExit
else:
    after=L[start:]; peak=max(after,key=lambda x:x[1])
    whole=max(L[home:],key=lambda x:x[1]); print(f'RESULT {name}: {len(L)} frames, the home screen is {100*L[home][1]:.1f}% white, the whitest frame of all {100*whole[1]:.1f}%, whitest once the app is up {100*peak[1]:.1f}%, our logo after {next((int(x[0]-L[start][0]) for x in L[start:] if x[4]),-1)} ms')
if sheet:
    P=[L[max(0,start-3)]]
    for x in L[max(0,start-2):]:
        a=P[-1][3].convert('L').resize((30,60)).tobytes(); b=x[3].convert('L').resize((30,60)).tobytes()
        if sum(abs(m-n) for m,n in zip(a,b))/1800>1.2: P.append(x)
    P=P[:30]; h=P[0][3].height; o=Image.new('RGB',(156*10,(h+16)*((len(P)+9)//10)),(200,30,30)); d=ImageDraw.Draw(o)
    for i,(t,w,k,im,_) in enumerate(P): o.paste(im,((i%10)*156,(i//10)*(h+16)+14)); d.text(((i%10)*156+4,(i//10)*(h+16)+1),f'{t-L[start][0]:.0f} ms',fill='white')
    o.save(sheet,quality=78)
