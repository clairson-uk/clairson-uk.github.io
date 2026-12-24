# how long is the screen white after the tap? reads a screen recording, every frame
import sys,av
from PIL import Image
f,name,sheet=sys.argv[1],sys.argv[2],sys.argv[3] if len(sys.argv)>3 else None
c=av.open(f); st=c.streams.video[0]; L=[]; ALL=[]; keep=[]; last=None
for fr in c.decode(st):
    im=fr.to_image(); w,h=im.size; s=im.resize((60,130)); g=s.convert('L').crop((6,20,54,110)); px=list(g.getdata()); white=sum(p>232 for p in px)/len(px); dark=sum(p<45 for p in px)/len(px); t=float(fr.pts*st.time_base)*1000
    k='WHITE' if white>.9 else 'dark' if dark>.85 else 'mix'; L.append((t,k,white,dark)); ALL.append((t,white,im.resize((150,int(150*h/w)))))
    if k!=last: keep.append((t,k,im.resize((180,int(180*h/w))))); last=k
end=float(st.duration*st.time_base)*1000 if st.duration else L[-1][0]
runs=[]
for i,(t,k,a,b) in enumerate(L):
    n=L[i+1][0] if i+1<len(L) else max(end,t)
    if runs and runs[-1][0]==k: runs[-1][2]=n
    else: runs.append([k,t,n])
W=sum(b-a for k,a,b in runs if k=='WHITE')
print(f'RESULT {name}: white for {W:.0f} ms | '+' > '.join(f'{k} {b-a:.0f}' for k,a,b in runs)+f' | frames {len(L)}')
print(f'   most white on screen in any one frame: {100*max(x[2] for x in L):.0f}%')
if sheet and len(sys.argv)>4:
    # every different frame of the opening, in order
    P=[ALL[0]]
    for x in ALL[1:]:
        a=P[-1][2].convert('L').resize((30,60)); b=x[2].convert('L').resize((30,60)); d=sum(abs(m-n) for m,n in zip(a.getdata(),b.getdata()))/1800
        if d>2: P.append(x)
    P=P[:44]; h=P[0][2].height; n=11; r=(len(P)+n-1)//n; o=Image.new('RGB',(156*n,(h+16)*r),(200,30,30))
    from PIL import ImageDraw
    dr=ImageDraw.Draw(o)
    for i,(t,w,im) in enumerate(P): o.paste(im,((i%n)*156,(i//n)*(h+16)+14)); dr.text(((i%n)*156+4,(i//n)*(h+16)+1),f'{t:.0f}ms',fill='white')
    o.save(sheet,quality=72)
elif sheet and keep:
    keep=keep[:14]; o=Image.new('RGB',(188*len(keep),keep[0][2].height),(200,30,30))
    for i,(t,k,im) in enumerate(keep): o.paste(im,(i*188,0))
    o.save(sheet,quality=70)
