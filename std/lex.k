/ gkapl lexer: APL source (UTF-8 bytes) -> token list
/ token = (kind ; value)
/   kind: `num `str `name `quad `fn `op `spec `punct

/ decode one UTF-8 codepoint at byte index i -> (codepoint ; byte length)
ud:{[bs;i] b:bs@i; $[b<128;(b;1); b<224;((((b-192)*64)+(bs@i+1)-128);2); b<240;(((((b-224)*4096)+((bs@i+1)-128)*64)+((bs@i+2)-128));3); (((((((b-240)*262144)+((bs@i+1)-128)*4096)+((bs@i+2)-128)*64))+((bs@i+3)-128));4)]}

/ glyph token by codepoint (nul when absent)
gl:{[cp] $[(cp<#gdt); gdt@cp; nul]}

tovec:{[x] $[(4:x)>0; ,x; x]}
fx:{[s] c0:ic s@0; $[(c0=46); 0.0$("0",s); $[(c0=45); $[(ic s@1)=46; 0.0$("-0",1_s); 0.0$s]; 0.0$s]]}
/ integer literal in signed 64-bit range? (text has no '.'/'e')
inrng:{[nb] bs:ic nb; n:#bs; neg:0; i:0; if[n>0; if[(bs@0)=45; neg:1; i:1]]; go:1; while[(i<n)&go; if[(bs@i)=48; i+:1]; if[i<n; if[~((bs@i)=48); go:0]]]; m:n-i; if[m=0; :1]; if[m>19; :0]; if[m<19; :1]; lim:$[neg; "9223372036854775808"; "9223372036854775807"]; lb:ic lim; j:0; r:1; while[(j<19)&(r=1); if[(bs@(i+j))>(lb@j); r:0]; if[((bs@(i+j))<(lb@j)); r=1; j:19]; j+:1]; :(r)}
pnum:{[nb] $["J" in nb; '"COMPLEX"; $[("." in nb)|("e" in nb); fx nb; $[inrng nb; 0j$nb; '"DOMAIN ERROR"]]]}

/ byte index just past an identifier starting at i
idend:{[bs;i] n:#bs; j:i; go:1; while[(j<n)&go; b:bs@j; ok:((b>64)&(b<91))|((b>96)&(b<123))|((b>47)&(b<58))|(b=95); if[ok; j+:1]; if[~ok; if[b>127; cp:ud[bs;j]@0; if[cp=8710; j+:ud[bs;j]@1]; if[~(cp=8710); go:0]]; if[b<128; go:0]]]; :(j)}

/ string literal starting at quote i -> (token ; next)
lxs:{[bs;i] n:#bs; j:i+1; out:""; done:0; while[(j<n)&~done; b:bs@j; nx:$[((j+1)<n); bs@(j+1); 0]; dbl:(b=39)&(nx=39); if[dbl; out:out,ci 39; j+:2]; if[(b=39)&~dbl; done:1; j+:1]; if[~(b=39); out:out,ci b; j+:1]]; if[~done; '"SYNTAX ERROR"]; :((`str;out);j)}

/ number starting at i -> (token ; next)
lxn:{[bs;i] n:#bs; j:i; hm:0; hase:0; hasj:0; go:1;
  while[(j<n)&go; b:bs@j;
    dg:(b>47)&(b<58); dt:b=46; ee:(b=69)|(b=101); jj:(b=74)|(b=106); nx:$[((j+1)<n); bs@(j+1); 0]; mn:(b=194)&(nx=175);
    if[dg|dt; j+:1]; if[ee; hase:1; j+:1]; if[jj; hasj:1; j+:1]; if[mn; hm:1; j+:2];
    if[~(dg|dt|ee|jj|mn); go:0]];
  raw:bs@(i+!j-i);
  nb:$[(hm=0)&(hase=0)&(hasj=0); ci raw; lxnorm[bs;i;j]];
  :((`num;pnum nb;nb);j)}
lxnorm:{[bs;i;j] out:""; k:i; while[k<j; b:bs@k; if[(b=194)&((k+1)<j)&((bs@(k+1))=175); out:out,"-"; k+:2]; if[~(b=194); out:out,ci $[(b=69)|(b=101); 101; ((b=74)|(b=106)); 74; b]; k+:1]]; :(out)}

/ identifier starting at i -> (token ; next)
lxi:{[bs;i] j:idend[bs;i]; :((`name;ci bs[i+!j-i]);j)}

/ non-ASCII starting at i -> (token ; next)
lxu:{[bs;i] n:#bs; dd:ud[bs;i]; cp:dd@0; ln:dd@1; t:$[(cp<#gdt); gdt@cp; nul]; rt:nul;
  if[~(nul~t); tk:t@0; tv:t@1;
    if[(tk=`spec)&(tv=`quad); j:i+ln; b1:$[(j<n); bs@j; 0];
      if[((b1>64)&(b1<91))|((b1>96)&(b1<123))|((b1>47)&(b1<58))|(b1=95); k:idend[bs;j]; rt:((`quad;ci bs[j+!k-j]);k)];
      if[nul~rt; dg:ic dfnglyph[`display]; if[~((i+#dg)>(#bs)); if[(bs@(i+!#dg))~dg; rt:((`fn;`display);i+#dg)]]];
      if[nul~rt; rt:((`fn;`execute);j)]];
    if[nul~rt; if[(tk=`punct)&(tv=`comment); j:i+ln; go:1; while[(j<n)&go; if[(bs@j)=10; go:0]; if[go; j+:1]]; rt:(nul;j)]];
    if[nul~rt; if[(tk=`spec)&((tv~`alpha)|(tv~`omega)|(tv~`nabla)); om:$[(tv~`alpha);`alphaop;$[(tv~`omega);`omegaop;`nablaop]]; dbl:0; dd2:nul; if[(i+ln)<n; dd2:ud[bs;i+ln]; dbl:(dd2@0)=cp]; if[dbl; rt:((`spec;om);i+ln+dd2@1)]; if[~dbl; rt:((`spec;tv);i+ln)]]];
    if[nul~rt; rt:(t;i+ln)]];
  if[nul~rt; if[cp=8710; j:idend[bs;i]; rt:((`name;ci bs[i+!j-i]);j)]];
  if[nul~rt; '"SYNTAX ERROR"]; :(rt)}
/ ASCII punctuation / glyph starting at i -> (token ; next)
lxp:{[bs;i] t:$[((bs@i)<#gdt); gdt@(bs@i); nul]; if[nul~t; '"SYNTAX ERROR"]; :((t;i+1))}
/ main lexer
lex:{[s] bs:tovec ic s; n:#bs; i:0;
  if[n>1; if[((bs@0)=35)&((bs@1)=33); go:1; while[(i<n)&go; if[(bs@i)=10; go:0]; if[go; i+:1]]; if[i<n; i+:1]]];
  tk:kv(256#0); nt:0; r:nul;
  while[i<n; b:bs@i; nx:$[((i+1)<n); bs@(i+1); 0];
    r:$[(b=32)|(b=9)|(b=13); (nul;i+1); b=10; ((`punct;`diamond);i+1); b=39; lxs[bs;i]; ((b>47)&(b<58))|((b=46)&(nx>47)&(nx<58)); lxn[bs;i]; (b=194)&(nx=175); lxn[bs;i]; (b<128)&(((b>64)&(b<91))|((b>96)&(b<123))|(b=95)); lxi[bs;i]; b>127; lxu[bs;i]; lxp[bs;i]];
    i:r@1; if[~(nul~r@0); if[~(nt<#tk); tk:tk,kv((#tk)#0)]; tk[nt]:r@0; nt+:1]];
  :(nt#tk)}
