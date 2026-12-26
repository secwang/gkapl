/ gkapl pure-K crypto helpers: Keccak-256, big-int, secp256k1, HMAC-SHA256,
/ EIP-712 / Hyperliquid signing. Loaded into the gkapl namespace.

/ Keccak-f[1600] constants and tables (64-bit lanes stored as 32-bit lo/hi)
kkM:4294967295j
kkRcLo:1j 32898j 32906j 2147516416j 32907j 2147483649j 2147516545j 32777j 138j 136j 2147516425j 2147483658j 2147516555j 139j 32905j 32771j 32770j 128j 32778j 2147483658j 2147516545j 32896j 2147483649j 2147516424j
kkRcHi:0j 0j 2147483648j 2147483648j 0j 0j 2147483648j 2147483648j 0j 0j 0j 0j 0j 2147483648j 2147483648j 2147483648j 2147483648j 2147483648j 0j 2147483648j 2147483648j 2147483648j 0j 2147483648j
kkRho:0j 1j 62j 28j 27j 36j 44j 6j 55j 20j 3j 10j 43j 25j 39j 41j 45j 15j 21j 8j 18j 2j 61j 56j 14j
kkDest:0j 10j 20j 5j 15j 16j 1j 11j 21j 6j 7j 17j 2j 12j 22j 23j 8j 18j 3j 13j 14j 24j 9j 19j 4j

/ rotate 64-bit lane (lo;hi) left by n bits
kkRot:{[lo;hi;n] m:n-32; if[n=0; :(lo;hi)]; if[n=32; :(hi;lo)]; if[n<32; :((((lo shift n) and kkM) or (hi shift (n-32))); (((hi shift n) and kkM) or (lo shift (n-32))))]; :((((hi shift m) and kkM) or (lo shift (m-32))); (((lo shift m) and kkM) or (hi shift (m-32)))) }

/ Keccak-f permutation on 25 lanes (lo;hi)
kkF:{[lo;hi] r:0; while[r<24; cL:5#0j; cH:5#0j; x:0; while[x<5; aL:0j; aH:0j; y:0; while[y<5; ii:x+5*y; aL:aL xor (lo@ii); aH:aH xor (hi@ii); y+:1]; cL[x]:aL; cH[x]:aH; x+:1]; dL:5#0j; dH:5#0j; x:0; while[x<5; xm:(x+4)-5*((x+4) div 5); xp:(x+1)-5*((x+1) div 5); rr:kkRot[cL@xp;cH@xp;1]; dL[x]:(cL@xm) xor (rr@0); dH[x]:(cH@xm) xor (rr@1); x+:1]; bL:25#0j; bH:25#0j; ii:0; while[ii<25; x:ii-5*(ii div 5); vL:(lo@ii) xor (dL@x); vH:(hi@ii) xor (dH@x); rr:kkRot[vL;vH;kkRho@ii]; dst:kkDest@ii; bL[dst]:rr@0; bH[dst]:rr@1; ii+:1]; ii:0; while[ii<25; x:ii-5*(ii div 5); y:ii div 5; i1:((x+1)-5*((x+1) div 5))+5*y; i2:((x+2)-5*((x+2) div 5))+5*y; n1L:(bL@i1) xor kkM; n1H:(bH@i1) xor kkM; lo[ii]:(bL@ii) xor (n1L and (bL@i2)); hi[ii]:(bH@ii) xor (n1H and (bH@i2)); ii+:1]; lo[0]:(lo@0) xor (kkRcLo@r); hi[0]:(hi@0) xor (kkRcHi@r); r+:1]; (lo;hi)}

/ Keccak-256 on a byte vector (ints 0..255) -> 32-byte vector
kkHashBytes:{[bs] b0:0j+bs; n:#b0; rem:(n+1)-136*((n+1) div 136); z:$[rem=0; 0; 136-rem]; m:b0,1j,(z#0j); last:(n+1+z)-1; m[last]:(m@last) xor 128j; lo:25#0j; hi:25#0j; blk:0; nb:(#m) div 136; while[blk<nb; lane:0; while[lane<17; p:(blk*136)+(8*lane); b0i:m@p; b1i:m@(p+1); b2i:m@(p+2); b3i:m@(p+3); b4i:m@(p+4); b5i:m@(p+5); b6i:m@(p+6); b7i:m@(p+7); lv:(b0i or (b1i shift 8) or (b2i shift 16) or (b3i shift 24)); hv:(b4i or (b5i shift 8) or (b6i shift 16) or (b7i shift 24)); lo[lane]:lo[lane] xor lv; hi[lane]:hi[lane] xor hv; lane+:1]; st:kkF[lo;hi]; lo:st@0; hi:st@1; blk+:1]; out:32#0j; lane:0; while[lane<4; lv:lo@lane; hv:hi@lane; p:8*lane; out[p]:lv and 255; out[p+1]:(lv shift -8) and 255; out[p+2]:(lv shift -16) and 255; out[p+3]:(lv shift -24) and 255; out[p+4]:hv and 255; out[p+5]:(hv shift -8) and 255; out[p+6]:(hv shift -16) and 255; out[p+7]:(hv shift -24) and 255; lane+:1]; out}

bmap:ci !256
kkHex:{[bs] hb[bmap[0j+bs]]}
kkUnhex:{[s] tx:cvec s; if[((#tx)>1); if[(tx@0)="0"; if[(tx@1)="x"; tx:2_tx]; if[(tx@1)="X"; tx:2_tx]]]; ic[bh[tx]]}
kkHash:{[s] kkHex[kkHashBytes[ic[cvec s]]]}

/ ---- 256-bit big integers (base 2^26, 10 limbs, little-endian) ----
kkB:67108864j
kkS:10
kkZero:10#0j
kkOne:1j 0j 0j 0j 0j 0j 0j 0j 0j 0j
kkP:67107887j 67108799j 67108863j 67108863j 67108863j 67108863j 67108863j 67108863j 67108863j 4194303j
kkN:3555649j 9937716j 33799165j 60472610j 45788892j 67108863j 67108863j 67108863j 67108863j 4194303j
kkGx:49813400j 10507973j 42833311j 57456440j 50502652j 60932801j 33958236j 49197398j 41875932j 1994649j
kkGy:51434680j 32777214j 21076420j 19044885j 16586676j 58999338j 38780864j 51484022j 41363107j 1183414j
kkR2p:43032832j 32014339j 1048576j 0j 0j 0j 0j 0j 0j 0j
kkR2n:42679075j 59114249j 54414478j 39056824j 60250440j 54653390j 56509884j 51878495j 25282203j 1689397j
kkN0P:35992881j
kkN0N:25735487j
kkPm2:67107885j 67108799j 67108863j 67108863j 67108863j 67108863j 67108863j 67108863j 67108863j 4194303j
kkNm2:3555647j 9937716j 33799165j 60472610j 45788892j 67108863j 67108863j 67108863j 67108863j 4194303j

bnCmp:{[a;b] i:kkS-1; c:0; while[(~(i<0))&(c=0); ai:a@i; bi:b@i; if[ai>bi; c:1]; if[ai<bi; c:-1]; i-:1]; c}
bnZero:{[a] r:1; i:0; while[i<kkS; if[(a@i)>0; r:0]; i+:1]; r}
bnAdd:{[a;b] t:kkS#0j; c:0j; i:0; while[i<kkS; v:(a@i)+(b@i)+c; q:v div kkB; t[i]:v-kkB*q; c:q; i+:1]; (t;c)}
bnSub:{[a;b] t:kkS#0j; br:0j; i:0; while[i<kkS; v:((a@i)-(b@i))-br; br:0; if[v<0; v:v+kkB; br:1]; t[i]:v; i+:1]; (t;br)}
bnModAdd:{[a;b;m] t:bnAdd[a;b]@0; if[(bnCmp[t;m])>(-1); t:bnSub[t;m]@0]; t}
bnModSub:{[a;b;m] $[(bnCmp[a;b])>(-1); bnSub[a;b]@0; bnAdd[a;bnSub[m;b]@0]@0]}
bnMulRaw:{[a;b] t:24#0j; i:0; while[i<kkS; ai:a@i; carry:0j; j:0; while[j<kkS; v:(t@(i+j))+(ai*(b@j))+carry; q:v div kkB; t[i+j]:v-kkB*q; carry:q; j+:1]; k:i+kkS; while[carry>0; v:(t@k)+carry; q:v div kkB; t[k]:v-kkB*q; carry:q; k+:1]; i+:1]; t}
bnMontMul:{[a;b;M;n0p] t:bnMulRaw[a;b]; i:0; while[i<kkS; u:(t@i)*n0p; u:u-kkB*(u div kkB); carry:0j; j:0; while[j<kkS; v:(t@(i+j))+(u*(M@j))+carry; q:v div kkB; t[i+j]:v-kkB*q; carry:q; j+:1]; k:i+kkS; while[carry>0; v:(t@k)+carry; q:v div kkB; t[k]:v-kkB*q; carry:q; k+:1]; i+:1]; out:kkS#0j; i:0; while[i<kkS; out[i]:t@(i+kkS); i+:1]; while[(bnCmp[out;M])>(-1); out:bnSub[out;M]@0]; out}
bnToMont:{[x;M;n0p;R2] bnMontMul[x;R2;M;n0p]}
bnFromMont:{[x;M;n0p] bnMontMul[x;kkOne;M;n0p]}
bnPowMont:{[base;ex;M;n0p;oneM] r:oneM; b:base; i:0; while[i<kkS; j:0; while[j<26; bit:((ex@i) shift (-j)) and 1j; if[bit>0; r:bnMontMul[r;b;M;n0p]]; b:bnMontMul[b;b;M;n0p]; j+:1]; i+:1]; r}
bnFromBytes:{[bs] r:kkS#0j; i:0; while[i<#bs; c:bs@i; j:0; while[j<kkS; v:((r@j)*256)+c; q:v div kkB; r[j]:v-kkB*q; c:q; j+:1]; i+:1]; r}
bnToBytes:{[a] r:kkS#0j; i:0; while[i<kkS; r[i]:a@i; i+:1]; out:32#0j; i:31; while[~(i<0); c:0j; j:kkS-1; while[~(j<0); v:(c*kkB)+(r@j); q:v div 256; r[j]:q; c:v-256*q; j-:1]; out[i]:c; i-:1]; out}

/ ---- HMAC-SHA256 / RFC6979 ----
kkShaBytes:{[bs] 0j+ic[bh[sha2[bmap[bs]]]]}
kkHmac:{[ky;ms] kb:$[((#ky)>64); kkShaBytes[ky]; 0j+ky]; kb:kb,((64-(#kb))#0j); ip:(64#54j) xor kb; op:(64#92j) xor kb; inner:kkShaBytes[ip,ms]; kkShaBytes[op,inner]}
kkRfc6979:{[privkb;h1] V:32#1j; K:32#0j; K:kkHmac[K;V,(,0j),privkb,h1]; V:kkHmac[K;V]; K:kkHmac[K;V,(,1j),privkb,h1]; V:kkHmac[K;V]; go:1; r:kkZero; while[go=1; V:kkHmac[K;V]; kk:bnFromBytes[V]; if[((bnCmp[kk;kkZero])>0)&((bnCmp[kk;kkN])<0); r:kk; go:0]; if[go=1; K:kkHmac[K;V,(,0j)]; V:kkHmac[K;V]]]; r}

/ ---- secp256k1 in Montgomery form (mod p) ----
kkAddP:{[a;b] bnModAdd[a;b;kkP]}
kkDblP:{[a] kkAddP[a;a]}
kkSubP:{[a;b] bnModSub[a;b;kkP]}
kkMulP:{[a;b] bnMontMul[a;b;kkP;kkN0P]}
kkOneP:bnToMont[kkOne;kkP;kkN0P;kkR2p]
kkGxM:bnToMont[kkGx;kkP;kkN0P;kkR2p]
kkGyM:bnToMont[kkGy;kkP;kkN0P;kkR2p]
kkOneN:bnToMont[kkOne;kkN;kkN0N;kkR2n]

jacDouble:{[P] X:P@0; Y:P@1; Z:P@2; if[bnZero[Z]=1; :(X;Y;Z)]; if[bnZero[Y]=1; :(kkZero;kkZero;kkZero)]; Y2:kkMulP[Y;Y]; X2:kkMulP[X;X]; XY2:kkMulP[X;Y2]; S:kkDblP[kkDblP[XY2]]; M3:kkAddP[kkDblP[X2];X2]; M3sq:kkMulP[M3;M3]; X3:kkSubP[M3sq;kkDblP[S]]; Y2sq:kkMulP[Y2;Y2]; Y8:kkDblP[kkDblP[kkDblP[Y2sq]]]; Y3:kkSubP[kkMulP[M3;kkSubP[S;X3]];Y8]; Z3:kkDblP[kkMulP[Y;Z]]; (X3;Y3;Z3)}

jacAddMixed:{[P;ax;ay] X1:P@0; Y1:P@1; Z1:P@2; if[bnZero[Z1]=1; :(ax;ay;kkOneP)]; Z1sq:kkMulP[Z1;Z1]; U2:kkMulP[ax;Z1sq]; Z1cu:kkMulP[Z1;Z1sq]; S2:kkMulP[ay;Z1cu]; H:kkSubP[U2;X1]; R:kkSubP[S2;Y1]; if[bnZero[H]=1; if[bnZero[R]=1; :jacDouble[P]]; :(kkZero;kkZero;kkZero)]; HH:kkMulP[H;H]; HHH:kkMulP[H;HH]; V:kkMulP[X1;HH]; X3:kkSubP[kkMulP[R;R];kkAddP[HHH;kkDblP[V]]]; Y3:kkSubP[kkMulP[R;kkSubP[V;X3]];kkMulP[Y1;HHH]]; Z3:kkMulP[Z1;H]; (X3;Y3;Z3)}

kkScalarMulG:{[k] R:(kkZero;kkZero;kkZero); b:259; while[~(b<0); R:jacDouble[R]; q:b div 26; rr:b-26*q; bit:((k@q) shift (-rr)) and 1j; if[bit>0; R:jacAddMixed[R;kkGxM;kkGyM]]; b-:1]; R}

kkAffine:{[P] X:P@0; Y:P@1; Z:P@2; if[bnZero[Z]=1; :(kkZero;kkZero)]; Zi:bnPowMont[Z;kkPm2;kkP;kkN0P;kkOneP]; Zi2:kkMulP[Zi;Zi]; Zi3:kkMulP[Zi2;Zi]; xM:kkMulP[X;Zi2]; yM:kkMulP[Y;Zi3]; (bnFromMont[xM;kkP;kkN0P];bnFromMont[yM;kkP;kkN0P])}

/ ---- ECDSA secp256k1 signing ----
kkEcdsaSign:{[privBytes;digestBytes] d:bnFromBytes[privBytes]; if[(bnZero[d]=1)|((bnCmp[d;kkN])>(-1)); '"PRIVATE KEY ERROR"]; z:bnFromBytes[digestBytes]; if[(bnCmp[z;kkN])>(-1); z:bnSub[z;kkN]@0]; zbytes:bnToBytes[z]; k:kkRfc6979[privBytes;zbytes]; Rj:kkScalarMulG[k]; xy:kkAffine[Rj]; rx:xy@0; ry:xy@1; xge:0; if[(bnCmp[rx;kkN])>(-1); xge:1]; r:$[xge=1; bnSub[rx;kkN]@0; rx]; rM:bnToMont[r;kkN;kkN0N;kkR2n]; dM:bnToMont[d;kkN;kkN0N;kkR2n]; zM:bnToMont[z;kkN;kkN0N;kkR2n]; rdM:bnMontMul[rM;dM;kkN;kkN0N]; tM:bnModAdd[zM;rdM;kkN]; kM:bnToMont[k;kkN;kkN0N;kkR2n]; kInvM:bnPowMont[kM;kkNm2;kkN;kkN0N;kkOneN]; sM:bnMontMul[kInvM;tM;kkN;kkN0N]; s:bnFromMont[sM;kkN;kkN0N]; flip:0; if[(bnCmp[bnAdd[s;s]@0;kkN])>(-1); s:bnSub[kkN;s]@0; flip:1]; recid:((ry@0) and 1j)+(2*xge); if[flip=1; recid:recid xor 1]; v:27+recid; (bnToBytes[r];bnToBytes[s];v)}

/ ---- JSON bool preservation + msgpack (for Hyperliquid action hashing) ----
kkBoolTag:1
kkMaskBools:{[s] bs:0j+ic cvec s; n:#bs; bs:bs,5#200j; o:""; insq:0; esc:0; i:0; while[i<n; b:bs@i; wq:insq; if[wq=1; o:o,bmap[b]; if[esc=1; esc:0]; if[esc=0; if[b=92; esc:1]; if[b=34; insq:0]]]; if[wq=0; if[b=34; insq:1; o:o,bmap[b]]; if[~(b=34); mt:0; if[((i+3)<n)&((bs@i)=116)&((bs@(i+1))=114)&((bs@(i+2))=117)&((bs@(i+3))=101); o:o,"\"@BT@\""; i+:3; mt:1]; if[mt=0; if[((i+4)<n)&((bs@i)=102)&((bs@(i+1))=97)&((bs@(i+2))=108)&((bs@(i+3))=115)&((bs@(i+4))=101); o:o,"\"@BF@\""; i+:4; mt:1]]; if[mt=0; o:o,bmap[b]]]]; i+:1]; o}
kk2u:{[v;nb] o:nb#0j; i:nb-1; x:0j+v; while[~(i<0); b:x-256*(x div 256); o[i]:b; x:x div 256; i-:1]; o}
kkMpStr:{[s] b:0j+ic[s]; n:#b; h:$[n<32; ,0j+160+n; $[n<256; (0j+217),0j+n; $[n<65536; (0j+218),kk2u[n;2]; (0j+219),kk2u[n;4]]]]; h,b}
kkMpIntA:{[v] $[v<128; ,v; $[(v<256); (0j+204),v; $[(v<65536); (0j+205),kk2u[v;2]; $[(v<4294967296); (0j+206),kk2u[v;4]; (0j+207),kk2u[v;8]]]]]}
kkMpInt:{[v] if[v<0; if[v<(-32); if[v<(-128); if[v<(-32768); if[v<(-2147483648); :(0j+211),kk2u[v+18446744073709551616;8]]; :(0j+210),kk2u[v+4294967296;4]]; :(0j+209),kk2u[v+65536;2]]; :(0j+208),kk2u[v+256;1]]; :,0j+256+v]; kkMpIntA[v]}
kkMpEnc:{[x] t:4:x; if[t=6; :,192j]; if[(t=3)|(t=-3); if[x~"@BT@"; :,195j]; if[x~"@BF@"; :,194j]; :kkMpStr[x]]; if[(t=4)|(t=-4); :kkMpStr[$x]]; if[t=5; ks:!x; vals:x[]; n:#ks; o:,0j+128+n; i:0; while[i<n; o:o,kkMpStr[$ks@i]; o:o,kkMpEnc[vals@i]; i+:1]; :o]; if[(t=0)|(t=-1)|(t=-2)|(t=-8)|(t=-9); n:#x; o:$[n<16; ,0j+144+n; $[n<65536; (0j+220),kk2u[n;2]; (0j+221),kk2u[n;4]]]; i:0; while[i<n; o:o,kkMpEnc[x@i]; i+:1]; :o]; if[(t=1)|(t=8); :kkMpInt[x]]; '"MSGPACK TYPE ERROR"}

/ ---- Hyperliquid L1 action signing ----
kkQ:{[s] "\"",s,"\""}
kkKv:{[k;v] kkQ[k],":",v}
kkIsTrue:{[v] $[(v~"@BT@"); 1; $[(v~"@BF@"); 0; $[((4:v)=1)|((4:v)=8); $[(v>0);1;0]; 0]]]}
kkAddrBytes:{[a] 0j+kkUnhex[a]}
kkHlSignRaw:{[raw] cfg:kj[kkMaskBools[raw]]; act:cfg[`action]; pv:0j+kkUnhex[cfg[`privateKey]]; nonce:0j+cfg[`nonce]; vv:cfg[`vaultAddress]; ex:cfg[`expiresAfter]; mnv:cfg[`isMainnet]; mn:$[(4:mnv)=6; 1; kkIsTrue[mnv]]; vb:$[((4:vv)=6); ,0j; (0j+1),kkAddrBytes[vv]]; eb:$[((4:ex)=6); 0#0j; (0j,kk2u[0j+ex;8])]; ah:kkHashBytes[kkMpEnc[act],(kk2u[nonce;8]),vb,eb]; dt:kkHashBytes[0j+ic["EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"]]; dom:kkHashBytes[dt,kkHashBytes[0j+ic["Exchange"]],kkHashBytes[0j+ic["1"]],(30#0j),kk2u[1337j;2],32#0j]; agt:kkHashBytes[0j+ic["Agent(string source,bytes32 connectionId)"]]; src:$[mn=1; "a"; "b"]; sh:kkHashBytes[agt,kkHashBytes[0j+ic[src]],ah]; dig:kkHashBytes[(25j 1j),dom,sh]; sg:kkEcdsaSign[pv;dig]; rh:kkHex[sg@0]; shx:kkHex[sg@1]; vv2:sg@2; ahx:kkHex[ah]; dhx:kkHex[dig]; dd:bnFromBytes[pv]; Q:kkAffine[kkScalarMulG[dd]]; pb:(bnToBytes[Q@0]),bnToBytes[Q@1]; ab:12_(kkHashBytes[pb]); addr:kkHex[ab]; "{",(kkKv["r";kkQ["0x",rh]]),",",(kkKv["s";kkQ["0x",shx]]),",",(kkKv["v";$vv2]),",",(kkKv["actionHash";kkQ["0x",ahx]]),",",(kkKv["digest";kkQ["0x",dhx]]),",",(kkKv["address";kkQ["0x",addr]]),"}"}
