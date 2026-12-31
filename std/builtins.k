/ gk reserved builtins exposed as lowercase ⎕<name> system functions.
/ The single name list drives all wrappers: each pair delegates to .r[`name].
brl:"nul draw dot vs sv atan2 div and or shift rot xor hypot encrypt decrypt setenv rename sqr abs sleep ic ci dj jd lt log exp sqrt floor ceil sin cos tan asin acos atan at ss sm lsq sinh cosh tanh erf erfc gamma lgamma rint trunc not kv vk val bd db hb bh zb bz md5 sha1 sha2 getenv svd lu qr ldu rref det mag prime factor gcd lcm modinv exit del do while if in bin binl lin dvl dv di gtime ltime tl mul inv choose round ssr ep timer watch jk kj"
qwrap:{[nm] "Q",nm,"::({[x] f:.r[`",nm,"]; f[x]};{[x;y] f:.r[`",nm,"]; f[x;y]});"}
binit:{[]if[1; s:""; nm:""; bs:ic brl; i:0; while[i<#bs; b:bs@i; if[b=32; if[(#nm)>0; s:s,(qwrap nm)]; nm:""]; if[~(b=32); nm:nm,ci b]; i+:1]; if[(#nm)>0; s:s,(qwrap nm)]; . s; :(nul)]}
binit[]
