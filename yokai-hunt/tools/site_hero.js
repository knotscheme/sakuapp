// トップの竹林：奥行きに合わせてゆっくり近づき、霧が流れ、赤鬼が霧の奥から現れてはかすむ。動かせない時は、元の絵のまま
{const H=document.querySelector('#hero'),im=H.querySelector('img'),cv=H.querySelector('canvas'),hd=document.querySelector('header');
new IntersectionObserver(([e])=>hd.classList.toggle('sky',e.isIntersecting),{rootMargin:'-57px 0px 0px'}).observe(H);
const gl=!matchMedia('(prefers-reduced-motion:reduce)').matches&&cv.getContext('webgl',{alpha:false,powerPreference:'low-power'});
if(gl)(async()=>{try{
const load=u=>new Promise((y,n)=>{const i=new Image;i.onload=()=>y(i);i.onerror=n;i.src=u}),I=await Promise.all([load('img/hero.webp'),load('img/hero_k.png')]);
const P=gl.createProgram();for(const [t,s] of [[gl.VERTEX_SHADER,'attribute vec2 p;void main(){gl_Position=vec4(p,0,1);}'],[gl.FRAGMENT_SHADER,`precision highp float;uniform sampler2D a,k;uniform vec2 r,c,m;uniform float t,z;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f*=f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float f(vec2 p){return n(p)*.55+n(p*2.1+7.)*.3+n(p*4.3+3.)*.15;}
void main(){vec2 q=vec2(gl_FragCoord.x,r.y-gl_FragCoord.y)/r,s=r.x/r.y>16./9.?vec2(1,r.y/r.x*16./9.):vec2(r.x/r.y*9./16.,1);vec2 u=c+(q-.5)*s/z,v=vec2(.515,.5);
float d=texture2D(k,u).r;float go=1.-exp(-t*.45);for(int i=0;i<3;i++){d=texture2D(k,v+(u-v)*(1.+(1.-go)*.09*d)+m*d).r;}
vec2 w=v+(u-v)*(1.+(1.-go)*.09*d)+m*d;w.x+=sin(t*.5+w.y*5.+w.x*9.)*.0011*smoothstep(.45,.0,w.y);
vec3 o=texture2D(a,w).rgb;vec2 g=texture2D(k,w).rg;
o=pow(o,vec3(.88))*1.12;
float A=f(vec2(w.x*3.2-t*.035,w.y*4.+t*.012)),B=f(vec2(w.x*5.5+t*.05,w.y*9.-t*.01)+11.);
float far=pow(1.-g.x,2.2),wave=.5-.5*cos(max(t-6.,0.)*.33);
float F=far*(.10+.42*smoothstep(.35,.8,A));
F+=g.y*(.92*exp(-t*.55)+.62*wave*smoothstep(.2,.7,A));
F+=smoothstep(.45,.95,w.y)*(1.-g.x*.75)*.34*smoothstep(.42,.85,B);
o=mix(o,vec3(.40,.47,.47)*(.75+.4*A),clamp(F,0.,.94));
o+=(h(gl_FragCoord.xy+fract(t)*61.)-.5)*.028;
gl_FragColor=vec4(o*min(1.,t*.9),1);}`]]){const o=gl.createShader(t);gl.shaderSource(o,s);gl.compileShader(o);if(!gl.getShaderParameter(o,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(o));gl.attachShader(P,o)}
gl.linkProgram(P);gl.useProgram(P);gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);gl.enableVertexAttribArray(0);gl.bindAttribLocation(P,0,'p');gl.vertexAttribPointer(gl.getAttribLocation(P,'p'),2,gl.FLOAT,false,0,0);
I.forEach((i,j)=>{gl.activeTexture(gl.TEXTURE0+j);gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());gl.texImage2D(gl.TEXTURE_2D,0,gl.RGB,gl.RGB,gl.UNSIGNED_BYTE,i);for(const k of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR)});
const U=n=>gl.getUniformLocation(P,n);gl.uniform1i(U('a'),0);gl.uniform1i(U('k'),1);const uR=U('r'),uC=U('c'),uM=U('m'),uT=U('t'),uZ=U('z');
let on=true,T=0,L=0,mx=0,my=0,tx=0,ty=0,raf=0;
const size=()=>{const b=cv.getBoundingClientRect();if(!b.width)return;const s=Math.min(devicePixelRatio||1,1.5,1700/b.width);cv.width=b.width*s;cv.height=b.height*s;gl.viewport(0,0,cv.width,cv.height);const m=b.width/b.height<1.05;gl.uniform2f(uR,cv.width,cv.height);gl.uniform2f(uC,m?(b.width/b.height>.62?.5:.543):.452,m?.505:.52);gl.uniform1f(uZ,m?1.05:1.17)};
const draw=x=>{raf=0;if(!on)return;if(x-L>30){T+=Math.min((x-L)/1e3,.1);L=x;mx+=(tx-mx)*.05;my+=(ty-my)*.05;gl.uniform2f(uM,mx+Math.sin(T*.21)*.004,my);gl.uniform1f(uT,T);gl.drawArrays(gl.TRIANGLES,0,3)}raf=requestAnimationFrame(draw)};
new ResizeObserver(size).observe(cv);size();
new IntersectionObserver(([e])=>{on=e.isIntersecting;if(on&&!raf)raf=requestAnimationFrame(draw)}).observe(cv);
if(matchMedia('(hover:hover)').matches)H.addEventListener('pointermove',e=>{tx=(e.clientX/innerWidth-.5)*-.012;ty=(e.clientY/innerHeight-.5)*-.006});
cv.addEventListener('webglcontextlost',()=>{cv.hidden=true;im.style.opacity=1});
raf=requestAnimationFrame(draw);cv.hidden=false;
}catch(e){cv.hidden=true}})()}
