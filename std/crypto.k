/ gkapl pure-k crypto helpers: keccak-256, big-int, secp256k1, hmac-sha256,
/ eip-712 / hyperliquid signing. lives in its own crypto namespace.

/ keccak-f[1600] constants and tables (64-bit lanes stored as 32-bit lo/hi)
kkm::4294967295j
kkrclo::1j 32898j 32906j 2147516416j 32907j 2147483649j 2147516545j 32777j 138j 136j 2147516425j 2147483658j 2147516555j 139j 32905j 32771j 32770j 128j 32778j 2147483658j 2147516545j 32896j 2147483649j 2147516424j
kkrchi::0j 0j 2147483648j 2147483648j 0j 0j 2147483648j 2147483648j 0j 0j 0j 0j 0j 2147483648j 2147483648j 2147483648j 2147483648j 2147483648j 0j 2147483648j 2147483648j 2147483648j 0j 2147483648j
kkrho::0j 1j 62j 28j 27j 36j 44j 6j 55j 20j 3j 10j 43j 25j 39j 41j 45j 15j 21j 8j 18j 2j 61j 56j 14j
kkdest::0j 10j 20j 5j 15j 16j 1j 11j 21j 6j 7j 17j 2j 12j 22j 23j 8j 18j 3j 13j 14j 24j 9j 19j 4j

/ rotate 64-bit lane (lo;hi) left by n bits
kkrot::{[lo;hi;n]if[1; m:n-32; if[n=0; :(lo;hi)]; if[n=32; :(hi;lo)]; if[n<32; :((((lo shift n) and kkm) or (hi shift (n-32))); (((hi shift n) and kkm) or (lo shift (n-32))))]; :((((hi shift m) and kkm) or (lo shift (m-32))); (((lo shift m) and kkm) or (hi shift (m-32))))] }

/ keccak-f permutation on 25 lanes (lo;hi)
kkf::{[lo;hi]if[1; r:0; while[r<24; cl:5#0j; ch:5#0j; x:0; while[x<5; al:0j; ah:0j; y:0; while[y<5; ii:x+5*y; al:al xor (lo@ii); ah:ah xor (hi@ii); y+:1]; cl[x]:al; ch[x]:ah; x+:1]; dl:5#0j; dh:5#0j; x:0; while[x<5; xm:(x+4)-5*((x+4) div 5); xp:(x+1)-5*((x+1) div 5); rr:kkrot[cl@xp;ch@xp;1]; dl[x]:(cl@xm) xor (rr@0); dh[x]:(ch@xm) xor (rr@1); x+:1]; bl:25#0j; bhv:25#0j; ii:0; while[ii<25; x:ii-5*(ii div 5); vl:(lo@ii) xor (dl@x); vh:(hi@ii) xor (dh@x); rr:kkrot[vl;vh;kkrho@ii]; dst:kkdest@ii; bl[dst]:rr@0; bhv[dst]:rr@1; ii+:1]; ii:0; while[ii<25; x:ii-5*(ii div 5); y:ii div 5; i1:((x+1)-5*((x+1) div 5))+5*y; i2:((x+2)-5*((x+2) div 5))+5*y; n1l:(bl@i1) xor kkm; n1h:(bhv@i1) xor kkm; lo[ii]:(bl@ii) xor (n1l and (bl@i2)); hi[ii]:(bhv@ii) xor (n1h and (bhv@i2)); ii+:1]; lo[0]:(lo@0) xor (kkrclo@r); hi[0]:(hi@0) xor (kkrchi@r); r+:1]; :((lo;hi))]}

/ keccak-256 on a byte vector (ints 0..255) -> 32-byte vector
kkhashbytes::{[bs]if[1; b0:0j+bs; n:#b0; rem:(n+1)-136*((n+1) div 136); z:$[rem=0; 0; 136-rem]; m:b0,1j,(z#0j); last:(n+1+z)-1; m[last]:(m@last) xor 128j; lo:25#0j; hi:25#0j; blk:0; nb:(#m) div 136; while[blk<nb; lane:0; while[lane<17; p:(blk*136)+(8*lane); b0i:m@p; b1i:m@(p+1); b2i:m@(p+2); b3i:m@(p+3); b4i:m@(p+4); b5i:m@(p+5); b6i:m@(p+6); b7i:m@(p+7); lv:(b0i or (b1i shift 8) or (b2i shift 16) or (b3i shift 24)); hv:(b4i or (b5i shift 8) or (b6i shift 16) or (b7i shift 24)); lo[lane]:lo[lane] xor lv; hi[lane]:hi[lane] xor hv; lane+:1]; st:kkf[lo;hi]; lo:st@0; hi:st@1; blk+:1]; out:32#0j; lane:0; while[lane<4; lv:lo@lane; hv:hi@lane; p:8*lane; out[p]:lv and 255; out[p+1]:(lv shift -8) and 255; out[p+2]:(lv shift -16) and 255; out[p+3]:(lv shift -24) and 255; out[p+4]:hv and 255; out[p+5]:(hv shift -8) and 255; out[p+6]:(hv shift -16) and 255; out[p+7]:(hv shift -24) and 255; lane+:1]; :(out)]}

kkhex::{[bs] hb[.k.gkapl.bmap[0j+bs]]}
kkunhex::{[s]if[1; tx:.k.gkapl.cvec s; if[((#tx)>1); if[(tx@0)="0"; if[(tx@1)="x"; tx:2_tx]; if[(tx@1)="X"; tx:2_tx]]]; :(ic[bh[tx]])]}
kkhash::{[s] kkhex[kkhashbytes[ic[.k.gkapl.cvec s]]]}

/ ---- 256-bit big integers (base 2^26, 10 limbs, little-endian) ----
kkb::67108864j
kks::10
kkzero::10#0j
kkone::1j 0j 0j 0j 0j 0j 0j 0j 0j 0j
kkp::67107887j 67108799j 67108863j 67108863j 67108863j 67108863j 67108863j 67108863j 67108863j 4194303j
kkn::3555649j 9937716j 33799165j 60472610j 45788892j 67108863j 67108863j 67108863j 67108863j 4194303j
kkgx::49813400j 10507973j 42833311j 57456440j 50502652j 60932801j 33958236j 49197398j 41875932j 1994649j
kkgy::51434680j 32777214j 21076420j 19044885j 16586676j 58999338j 38780864j 51484022j 41363107j 1183414j
kkr2p::43032832j 32014339j 1048576j 0j 0j 0j 0j 0j 0j 0j
kkr2n::42679075j 59114249j 54414478j 39056824j 60250440j 54653390j 56509884j 51878495j 25282203j 1689397j
kkn0p::35992881j
kkn0n::25735487j
kkpm2::67107885j 67108799j 67108863j 67108863j 67108863j 67108863j 67108863j 67108863j 67108863j 4194303j
kknm2::3555647j 9937716j 33799165j 60472610j 45788892j 67108863j 67108863j 67108863j 67108863j 4194303j

bncmp::{[a;b]if[1; i:kks-1; c:0; while[(~(i<0))&(c=0); ai:a@i; bi:b@i; if[ai>bi; c:1]; if[ai<bi; c:-1]; i-:1]; :(c)]}
bnzero::{[a]if[1; r:1; i:0; while[i<kks; if[(a@i)>0; r:0]; i+:1]; :(r)]}
bnadd::{[a;b]if[1; t:kks#0j; c:0j; i:0; while[i<kks; v:(a@i)+(b@i)+c; q:v div kkb; t[i]:v-kkb*q; c:q; i+:1]; :((t;c))]}
bnsub::{[a;b]if[1; t:kks#0j; br:0j; i:0; while[i<kks; v:((a@i)-(b@i))-br; br:0; if[v<0; v:v+kkb; br:1]; t[i]:v; i+:1]; :((t;br))]}
bnmodadd::{[a;b;m]if[1; t:bnadd[a;b]@0; if[(bncmp[t;m])>(-1); t:bnsub[t;m]@0]; :(t)]}
bnmodsub::{[a;b;m] $[(bncmp[a;b])>(-1); bnsub[a;b]@0; bnadd[a;bnsub[m;b]@0]@0]}
bnmulraw::{[a;b]if[1; t:24#0j; i:0; while[i<kks; ai:a@i; carry:0j; j:0; while[j<kks; v:(t@(i+j))+(ai*(b@j))+carry; q:v div kkb; t[i+j]:v-kkb*q; carry:q; j+:1]; k:i+kks; while[carry>0; v:(t@k)+carry; q:v div kkb; t[k]:v-kkb*q; carry:q; k+:1]; i+:1]; :(t)]}
bnmontmul::{[a;b;m;n0p]if[1; t:bnmulraw[a;b]; i:0; while[i<kks; u:(t@i)*n0p; u:u-kkb*(u div kkb); carry:0j; j:0; while[j<kks; v:(t@(i+j))+(u*(m@j))+carry; q:v div kkb; t[i+j]:v-kkb*q; carry:q; j+:1]; k:i+kks; while[carry>0; v:(t@k)+carry; q:v div kkb; t[k]:v-kkb*q; carry:q; k+:1]; i+:1]; out:kks#0j; i:0; while[i<kks; out[i]:t@(i+kks); i+:1]; while[(bncmp[out;m])>(-1); out:bnsub[out;m]@0]; :(out)]}
bntomont::{[x;m;n0p;r2] bnmontmul[x;r2;m;n0p]}
bnfrommont::{[x;m;n0p] bnmontmul[x;kkone;m;n0p]}
bnpowmont::{[base;ex;m;n0p;onem]if[1; r:onem; b:base; i:0; while[i<kks; j:0; while[j<26; bit:((ex@i) shift (-j)) and 1j; if[bit>0; r:bnmontmul[r;b;m;n0p]]; b:bnmontmul[b;b;m;n0p]; j+:1]; i+:1]; :(r)]}
bnfrombytes::{[bs]if[1; r:kks#0j; i:0; while[i<#bs; c:bs@i; j:0; while[j<kks; v:((r@j)*256)+c; q:v div kkb; r[j]:v-kkb*q; c:q; j+:1]; i+:1]; :(r)]}
bntobytes::{[a]if[1; r:kks#0j; i:0; while[i<kks; r[i]:a@i; i+:1]; out:32#0j; i:31; while[~(i<0); c:0j; j:kks-1; while[~(j<0); v:(c*kkb)+(r@j); q:v div 256; r[j]:q; c:v-256*q; j-:1]; out[i]:c; i-:1]; :(out)]}

/ ---- hmac-sha256 / rfc6979 ----
kkshabytes::{[bs] 0j+ic[bh[sha2[.k.gkapl.bmap[bs]]]]}
kkhmac::{[ky;ms]if[1; kb:$[((#ky)>64); kkshabytes[ky]; 0j+ky]; kb:kb,((64-(#kb))#0j); ip:(64#54j) xor kb; op:(64#92j) xor kb; inner:kkshabytes[ip,ms]; :(kkshabytes[op,inner])]}
kkrfc6979::{[privkb;h1]if[1; v:32#1j; k:32#0j; k:kkhmac[k;v,(,0j),privkb,h1]; v:kkhmac[k;v]; k:kkhmac[k;v,(,1j),privkb,h1]; v:kkhmac[k;v]; go:1; r:kkzero; while[go=1; v:kkhmac[k;v]; kk:bnfrombytes[v]; if[((bncmp[kk;kkzero])>0)&((bncmp[kk;kkn])<0); r:kk; go:0]; if[go=1; k:kkhmac[k;v,(,0j)]; v:kkhmac[k;v]]]; :(r)]}

/ ---- secp256k1 in montgomery form (mod p) ----
kkaddp::{[a;b] bnmodadd[a;b;kkp]}
kkdblp::{[a] kkaddp[a;a]}
kksubp::{[a;b] bnmodsub[a;b;kkp]}
kkmulp::{[a;b] bnmontmul[a;b;kkp;kkn0p]}
kkonep::bntomont[kkone;kkp;kkn0p;kkr2p]
kkgxm::bntomont[kkgx;kkp;kkn0p;kkr2p]
kkgym::bntomont[kkgy;kkp;kkn0p;kkr2p]
kkonen::bntomont[kkone;kkn;kkn0n;kkr2n]

jacdouble::{[p]if[1; x:p@0; y:p@1; z:p@2; if[bnzero[z]=1; :(x;y;z)]; if[bnzero[y]=1; :(kkzero;kkzero;kkzero)]; y2:kkmulp[y;y]; x2:kkmulp[x;x]; xy2:kkmulp[x;y2]; s:kkdblp[kkdblp[xy2]]; m3:kkaddp[kkdblp[x2];x2]; m3sq:kkmulp[m3;m3]; x3:kksubp[m3sq;kkdblp[s]]; y2sq:kkmulp[y2;y2]; y8:kkdblp[kkdblp[kkdblp[y2sq]]]; y3:kksubp[kkmulp[m3;kksubp[s;x3]];y8]; z3:kkdblp[kkmulp[y;z]]; :((x3;y3;z3))]}

jacaddmixed::{[p;ax;ay]if[1; x1:p@0; y1:p@1; z1:p@2; if[bnzero[z1]=1; :(ax;ay;kkonep)]; z1sq:kkmulp[z1;z1]; u2:kkmulp[ax;z1sq]; z1cu:kkmulp[z1;z1sq]; s2:kkmulp[ay;z1cu]; h:kksubp[u2;x1]; r:kksubp[s2;y1]; if[bnzero[h]=1; if[bnzero[r]=1; :jacdouble[p]]; :(kkzero;kkzero;kkzero)]; hh:kkmulp[h;h]; hhh:kkmulp[h;hh]; v:kkmulp[x1;hh]; x3:kksubp[kkmulp[r;r];kkaddp[hhh;kkdblp[v]]]; y3:kksubp[kkmulp[r;kksubp[v;x3]];kkmulp[y1;hhh]]; z3:kkmulp[z1;h]; :((x3;y3;z3))]}

kkscalarmulg::{[k]if[1; r:(kkzero;kkzero;kkzero); b:259; while[~(b<0); r:jacdouble[r]; q:b div 26; rr:b-26*q; bit:((k@q) shift (-rr)) and 1j; if[bit>0; r:jacaddmixed[r;kkgxm;kkgym]]; b-:1]; :(r)]}

kkaffine::{[p]if[1; x:p@0; y:p@1; z:p@2; if[bnzero[z]=1; :(kkzero;kkzero)]; zi:bnpowmont[z;kkpm2;kkp;kkn0p;kkonep]; zi2:kkmulp[zi;zi]; zi3:kkmulp[zi2;zi]; xm:kkmulp[x;zi2]; ym:kkmulp[y;zi3]; :((bnfrommont[xm;kkp;kkn0p];bnfrommont[ym;kkp;kkn0p]))]}

/ ---- ecdsa secp256k1 signing ----
kkecdsasign::{[privbytes;digestbytes]if[1; d:bnfrombytes[privbytes]; if[(bnzero[d]=1)|((bncmp[d;kkn])>(-1)); '"PRIVATE KEY ERROR"]; z:bnfrombytes[digestbytes]; if[(bncmp[z;kkn])>(-1); z:bnsub[z;kkn]@0]; zbytes:bntobytes[z]; k:kkrfc6979[privbytes;zbytes]; rj:kkscalarmulg[k]; xy:kkaffine[rj]; rx:xy@0; ry:xy@1; xge:0; if[(bncmp[rx;kkn])>(-1); xge:1]; r:$[xge=1; bnsub[rx;kkn]@0; rx]; rm:bntomont[r;kkn;kkn0n;kkr2n]; dm:bntomont[d;kkn;kkn0n;kkr2n]; zm:bntomont[z;kkn;kkn0n;kkr2n]; rdm:bnmontmul[rm;dm;kkn;kkn0n]; tm:bnmodadd[zm;rdm;kkn]; km:bntomont[k;kkn;kkn0n;kkr2n]; kinvm:bnpowmont[km;kknm2;kkn;kkn0n;kkonen]; smv:bnmontmul[kinvm;tm;kkn;kkn0n]; s:bnfrommont[smv;kkn;kkn0n]; flip:0; if[(bncmp[bnadd[s;s]@0;kkn])>(-1); s:bnsub[kkn;s]@0; flip:1]; recid:((ry@0) and 1j)+(2*xge); if[flip=1; recid:recid xor 1]; v:27+recid; :((bntobytes[r];bntobytes[s];v))]}

/ ---- json bool preservation + msgpack (for hyperliquid action hashing) ----
kkmaskbools::{[s]if[1; bs:0j+ic .k.gkapl.cvec s; n:#bs; bs:bs,5#200j; o:""; insq:0; esc:0; i:0; while[i<n; b:bs@i; wq:insq; if[wq=1; o:o,.k.gkapl.bmap[b]; if[esc=1; esc:0]; if[esc=0; if[b=92; esc:1]; if[b=34; insq:0]]]; if[wq=0; if[b=34; insq:1; o:o,.k.gkapl.bmap[b]]; if[~(b=34); mt:0; if[((i+3)<n)&((bs@i)=116)&((bs@(i+1))=114)&((bs@(i+2))=117)&((bs@(i+3))=101); o:o,"\"@BT@\""; i+:3; mt:1]; if[mt=0; if[((i+4)<n)&((bs@i)=102)&((bs@(i+1))=97)&((bs@(i+2))=108)&((bs@(i+3))=115)&((bs@(i+4))=101); o:o,"\"@BF@\""; i+:4; mt:1]]; if[mt=0; o:o,.k.gkapl.bmap[b]]]]; i+:1]; :(o)]}
kk2u::{[v;nb]if[1; o:nb#0j; i:nb-1; x:0j+v; while[~(i<0); b:x-256*(x div 256); o[i]:b; x:x div 256; i-:1]; :(o)]}
kkmpstr::{[s]if[1; b:0j+ic[s]; n:#b; h:$[n<32; ,0j+160+n; $[n<256; (0j+217),0j+n; $[n<65536; (0j+218),kk2u[n;2]; (0j+219),kk2u[n;4]]]]; :(h,b)]}
kkmpinta::{[v] $[v<128; ,v; $[(v<256); (0j+204),v; $[(v<65536); (0j+205),kk2u[v;2]; $[(v<4294967296); (0j+206),kk2u[v;4]; (0j+207),kk2u[v;8]]]]]}
kkmpint::{[v]if[1; if[v<0; if[v<(-32); if[v<(-128); if[v<(-32768); if[v<(-2147483648); :(0j+211),kk2u[v+18446744073709551616;8]]; :(0j+210),kk2u[v+4294967296;4]]; :(0j+209),kk2u[v+65536;2]]; :(0j+208),kk2u[v+256;1]]; :,0j+256+v]; :(kkmpinta[v])]}
kkmpenc::{[x]if[1; t:4:x; if[t=6; :,192j]; if[(t=3)|(t=-3); if[x~"@BT@"; :,195j]; if[x~"@BF@"; :,194j]; :kkmpstr[x]]; if[(t=4)|(t=-4); :kkmpstr[$x]]; if[t=5; ks:!x; vals:x[]; n:#ks; o:,0j+128+n; i:0; while[i<n; o:o,kkmpstr[$ks@i]; o:o,kkmpenc[vals@i]; i+:1]; :o]; if[(t=0)|(t=-1)|(t=-2)|(t=-8)|(t=-9); n:#x; o:$[n<16; ,0j+144+n; $[n<65536; (0j+220),kk2u[n;2]; (0j+221),kk2u[n;4]]]; i:0; while[i<n; o:o,kkmpenc[x@i]; i+:1]; :o]; if[(t=1)|(t=8); :kkmpint[x]]; :('"MSGPACK TYPE ERROR")]}

/ ---- hyperliquid l1 action signing ----
kkq::{[s] "\"",s,"\""}
kkkv::{[k;v] kkq[k],":",v}
kkistrue::{[v] $[(v~"@BT@"); 1; $[(v~"@BF@"); 0; $[((4:v)=1)|((4:v)=8); $[(v>0);1;0]; 0]]]}
kkaddrbytes::{[a] 0j+kkunhex[a]}
kkhlsignraw::{[raw]if[1; cfg:kj[kkmaskbools[raw]]; act:cfg[`action]; pv:0j+kkunhex[cfg[`privateKey]]; nonce:0j+cfg[`nonce]; vv:cfg[`vaultAddress]; ex:cfg[`expiresAfter]; mnv:cfg[`isMainnet]; mn:$[(4:mnv)=6; 1; kkistrue[mnv]]; vb:$[((4:vv)=6); ,0j; (0j+1),kkaddrbytes[vv]]; eb:$[((4:ex)=6); 0#0j; (0j,kk2u[0j+ex;8])]; ah:kkhashbytes[kkmpenc[act],(kk2u[nonce;8]),vb,eb]; dt:kkhashbytes[0j+ic["EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"]]; dom:kkhashbytes[dt,kkhashbytes[0j+ic["Exchange"]],kkhashbytes[0j+ic["1"]],(30#0j),kk2u[1337j;2],32#0j]; agt:kkhashbytes[0j+ic["Agent(string source,bytes32 connectionId)"]]; src:$[mn=1; "a"; "b"]; sh:kkhashbytes[agt,kkhashbytes[0j+ic[src]],ah]; dig:kkhashbytes[(25j 1j),dom,sh]; sg:kkecdsasign[pv;dig]; rh:kkhex[sg@0]; shx:kkhex[sg@1]; vv2:sg@2; ahx:kkhex[ah]; dhx:kkhex[dig]; dd:bnfrombytes[pv]; q:kkaffine[kkscalarmulg[dd]]; pb:(bntobytes[q@0]),bntobytes[q@1]; ab:12_(kkhashbytes[pb]); addr:kkhex[ab]; :("{",(kkkv["r";kkq["0x",rh]]),",",(kkkv["s";kkq["0x",shx]]),",",(kkkv["v";$vv2]),",",(kkkv["actionHash";kkq["0x",ahx]]),",",(kkkv["digest";kkq["0x",dhx]]),",",(kkkv["address";kkq["0x",addr]]),"}")]}
