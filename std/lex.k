/ gkapl lexer: APL source (UTF-8 bytes) -> token list
/ token = (kind ; value)
/   kind: `num `str `name `quad `fn `op `spec `punct

/ decode one UTF-8 codepoint at byte index i -> (codepoint ; byte length)
ud:{[bs;i]if[1; b:bs@i; :($[b<128;(b;1); b<224;((((b-192)*64)+(bs@i+1)-128);2); b<240;(((((b-224)*4096)+((bs@i+1)-128)*64)+((bs@i+2)-128));3); (((((((b-240)*262144)+((bs@i+1)-128)*4096)+((bs@i+2)-128)*64))+((bs@i+3)-128));4)])]}

/ glyph token by codepoint (nul when absent)
gl:{[cp] $[(cp<#gdt); gdt@cp; nul]}

apc:{[s;c] s,ci c}
gbt:{[bs;k] $[k<#bs; bs@k; 0]}
tovec:{[x] $[(4:x)>0; ,x; x]}
digb:{[b] (b>47)&b<58}
alpb:{[b] ((b>64)&b<91)|((b>96)&b<123)|(b=95)}
issp:{[b] (b=32)|(b=9)|(b=13)}

/ parse numeric token text (ASCII, '-' high minus, 'e' exponent) -> number
fx:{[s]if[1; c0:ic s@0; :($[(c0=46); 0.0$("0",s); $[(c0=45); $[(ic s@1)=46; 0.0$("-0",1_s); 0.0$s]; 0.0$s]])]}
/ integer literal in signed 64-bit range? (text has no '.'/'e')
inrng:{[nb]if[1; bs:ic nb; n:#bs; neg:0; i:0; if[n>0; if[(bs@0)=45; neg:1; i:1]]; go:1; while[(i<n)&go; if[(bs@i)=48; i+:1]; if[i<n; if[~((bs@i)=48); go:0]]]; m:n-i; if[m=0; :1]; if[m>19; :0]; if[m<19; :1]; lim:$[neg; "9223372036854775808"; "9223372036854775807"]; lb:ic lim; j:0; r:1; while[(j<19)&(r=1); if[(bs@(i+j))>(lb@j); r:0]; if[((bs@(i+j))<(lb@j)); r=1; j:19]; j+:1]; :(r)]}
pnum:{[nb] $["J" in nb; '"COMPLEX"; $[("." in nb)|("e" in nb); fx nb; $[inrng nb; 0j$nb; '"DOMAIN ERROR"]]]}

/ byte index just past an identifier starting at i
idend:{[bs;i]if[1; n:#bs; j:i; go:1; while[(j<n)&go; b:bs@j; ascii:(alpb b)|(digb b); if[ascii; j+:1]; if[~ascii; if[b>127; dd:ud[bs;j]; if[(dd@0)=8710; j+:dd@1]; if[~((dd@0)=8710); go:0]]; if[b<128; go:0]]]; :(j)]}

/ string literal starting at quote i -> (tokens; next)
lxs:{[bs;i]if[1; n:#bs; j:i+1; out:""; done:0; while[(j<n)&~done; b:bs@j; dbl:(b=39)&((j+1)<n)&((gbt[bs;j+1])=39); quo:(b=39)&~dbl; if[dbl; out:out,ci 39; j+:2]; if[quo; done:1; j+:1]; if[(~dbl)&(~quo); out:out,ci b; j+:1]]; if[~done; '"SYNTAX ERROR"]; :(((,(`str;out));j))]}

/ number starting at i -> (tokens; next)
lxn:{[bs;i]if[1; n:#bs; nb:""; go:1; while[(i<n)&go; b:bs@i; isdig:digb b; isdot:(b=46); isexp:(b=69)|(b=101); ismin:(b=194)&((i+1)<n)&((gbt[bs;i+1])=175); isj:(b=74)|(b=106); if[isdig|isdot; nb:apc[nb;b]; i+:1]; if[isexp; nb:apc[nb;101]; i+:1]; if[ismin; nb:apc[nb;45]; i+:2]; if[isj; nb:apc[nb;74]; i+:1]; if[~(isdig|isdot|isexp|ismin|isj); go:0]]; :(((,(`num;pnum nb;nb));i))]}

/ identifier starting at i -> (tokens; next)
lxi:{[bs;i]if[1; j:idend[bs;i]; :(((,(`name;ci bs[i+!j-i]));j))]}

/ non-ASCII starting at i -> (tokens; next)
lxu:{[bs;i]if[1; n:#bs; dd:ud[bs;i]; cp:dd@0; ln:dd@1; ret:nul; t:gl cp; if[~(nul~t); tk:t@0; tv:t@1; if[(tk=`spec)&(tv=`quad); j:i+ln; if[(j<n)&((alpb bs@j)|(digb bs@j)); k:idend[bs;j]; ret:((,(`quad;ci bs[j+!k-j]));k)]; if[ret~nul; dg:ic dfnglyph[`display]; if[~((i+#dg)>(#bs)); if[(bs@(i+!#dg))~dg; ret:((,(`fn;`display));i+#dg)]]]; if[ret~nul; ret:((,(`fn;`execute));j)]]; if[ret~nul; if[(tk=`punct)&(tv=`comment); j:i+ln; while[(j<n)&~((gbt[bs;j])=10); j+:1]; ret:((());j)]]; if[ret~nul; if[(tk=`spec)&((tv~`alpha)|(tv~`omega)|(tv~`nabla)); om:$[(tv~`alpha);`alphaop;$[(tv~`omega);`omegaop;`nablaop]]; dbl:0; if[(i+ln)<n; dd2:ud[bs;i+ln]; dbl:(dd2@0)=cp]; $[dbl; ret:((,(`spec;om));i+ln+dd2@1); ret:((,(`spec;tv));i+ln)]]]; if[ret~nul; ret:((,t);i+ln)]]; if[ret~nul; if[cp=8710; j:idend[bs;i]; ret:((,(`name;ci bs[i+!j-i]));j)]]; if[ret~nul; '"SYNTAX ERROR"]; :(ret)]}
/ ASCII punctuation / glyph starting at i -> (tokens; next)
lxp:{[bs;i]if[1; t:gl bs@i; if[nul~t; '"SYNTAX ERROR"]; :(((,t);i+1))]}
/ main lexer
lex:{[s]if[1; bs:tovec ic s; n:#bs; i:0; if[n>1; if[((bs@0)=35)&((bs@1)=33); while[(i<n)&~((bs@i)=10); i+:1]; if[i<n; i+:1]]]; ts:kv 0#0; r:nul; while[i<n; b:bs@i; nx:gbt[bs;i+1]; if[issp b; i+:1]; if[b=10; ts:ts,,(`punct;`diamond); i+:1]; if[b=39; r:lxs[bs;i]; ts:ts,r@0; i:r@1]; if[(digb b)|((b=46)&digb nx); r:lxn[bs;i]; ts:ts,r@0; i:r@1]; if[(b=194)&(nx=175); r:lxn[bs;i]; ts:ts,r@0; i:r@1]; if[(b<128)&alpb b; r:lxi[bs;i]; ts:ts,r@0; i:r@1]; if[(b>127)&(~((b=194)&(nx=175))); r:lxu[bs;i]; ts:ts,r@0; i:r@1]; if[(b=46)&~(digb nx); r:lxp[bs;i]; ts:ts,r@0; i:r@1]; if[(b<128)&(~(issp b))&(~(b=10))&(~(b=39))&(~(alpb b))&(~(digb b))&(~(b=46)); r:lxp[bs;i]; ts:ts,r@0; i:r@1]]; :(ts)]}
