/ gkapl parser + compiler: APL tokens -> gk source (evaluated in gkapl namespace)

/ ---------- token helpers ----------
iskv:{[t;k;v] $[((t@0)=k); $[((t@1)=v);1;0]; 0]}
isp:{[t;v] $[((t@0)=`punct); $[((t@1)=v);1;0]; 0]}
isopent:{[t] $[((t@0)=`punct); ((t@1)=`lp)|((t@1)=`lb)|((t@1)=`lc); 0]}
iscloset:{[t] $[((t@0)=`punct); ((t@1)=`rp)|((t@1)=`rb)|((t@1)=`rc); 0]}
sx:{[xs] joins["";xs]}
joins:{[sep;xs] n:#xs; r:""; i:0; while[i<n; r:$[i=0; xs@i; r,sep,xs@i]; i+:1]; r}

/ extract block starting at an open token -> (inner ; rest after close)
blk:{[ts;o;c] n:#ts; i:1; d:1; while[(i<n)&(d>0); t:ts@i; if[isp[t;o]; d+:1]; if[isp[t;c]; d-:1]; i+:1]; $[(d>0); '"SYNTAX ERROR"; ((ts@(1+!i-2)); (i_ts))]}

/ split token list on punct separator at nesting depth 0
splitby:{[ts;k] res:kv 0#0; cur:kv 0#0; d:0; i:0; n:#ts; while[i<n; t:ts@i; sep:isp[t;k]; if[sep&(d=0); res:res,,cur; cur:kv 0#0]; if[~(sep&(d=0)); cur:cur,,t; if[isopent t; d+:1]; if[iscloset t; d-:1]]; i+:1]; res:res,,cur; res}

/ ---------- context ----------
/ ctx = (top ; vars dict symbol->kind ; spec dict symbol->source)
mctx:{[top;spec] (top;.();spec)}
cstk:kv 0#0
pushlv:{d:.(); d.zz:nul; cstk::cstk,,d}
poplv:{cstk::(-1)_cstk}
putlv:{[nm;kind] n:#cstk; if[n>0; d:cstk@(n-1); d[`$(men nm)]:kind; cstk:: @[cstk;(n-1);:;d]]}
getlv:{[nm] k:`$(men nm); n:#cstk; r:nul; i:n-1; while[~(i<0); v:(cstk@i)[k]; if[~(nul~v); r:v; i:-1]; i-:1]; r}
vkind:{[ctx;nm] v:getlv nm; $[nul~v; `glob; v]}
setvar:{[ctx;nm;kind] putlv[nm;kind]; ctx}
setspec:{[ctx;k;v] ((ctx@0);(ctx@1); @[ctx@2;k;:;v])}
getspec:{[ctx;k] sp:ctx@2; v:sp[k]; $[nul~v; $[(k=`alpha);'"VALUE ERROR"; $[(k=`omega);'"VALUE ERROR"; $[(k=`alphaop);'"SYNTAX ERROR"; $[(k=`omegaop);'"SYNTAX ERROR"; $[(k=`nabla);'"SYNTAX ERROR"; "0j"]]]]]; v]}

/ global variable lookup (eval inside gkapl namespace)
qlc:{[s] bs:ic s; o:""; i:0; n:#bs; while[i<n; b:bs@i; if[(b>64)&(b<91); b+:32]; o:o,ci b; i+:1]; o}
qsrc:{[v] q:qlc v; $[q~"io";"sIO"; $[q~"ct";"sCT"; $[q~"pp";"sPP"; $[q~"pw";"sPW"; $[q~"ml";"sML"; $[q~"rl";"sRL"; $[((#q)>2); $[(3#q)~"sql"; ("S",q); ("Q",q)]; ("Q",q)]]]]]]]}
lkg:{[qn] r:@[{. x};qn;:]; $[((r@0)=1); 0; isfn[r@1]]}
lkgv:{[qn] r:@[{. x};qn;:]; $[((r@0)=1); nul; r@1]}
isopv:{[v] $[((4:v)=0)&((#v)=3); ((v@0)~`dop)&((4:(v@1))=7); 0]}
lkgop:{[qn] r:@[{. x};qn;:]; $[((r@0)=1); 0; isopv[r@1]]}
isfname:{[nm;ctx] kd:vkind[ctx;nm]; $[(kd=`fn);1; $[(kd=`val);0; lkg[men nm]]]}

/ ---------- expression parser ----------
pe:{[ts;ctx] $[(#ts)=0; '"SYNTAX ERROR"; 0]; $[assignstart[ts;ctx]; passign[ts;ctx]; fnstart[ts;ctx]; pefn[ts;ctx]; peval[ts;ctx]]}

fnstart:{[ts;ctx] t:ts@0; k:t@0; r:0; if[(k=`fn)|isp[t;`lc]; r:1]; if[isp[t;`lp]; r:isparenfn[ts;ctx]]; if[k=`name; r:isfname[t@1;ctx]]; if[k=`quad; r:lkg[qsrc t@1]]; if[k=`spec; if[iskv[t;`spec;`alphaop]; r:1]; if[iskv[t;`spec;`omegaop]; r:1]; if[iskv[t;`spec;`nabla]; r:1]; if[iskv[t;`spec;`nablaop]; r:1]]; r}

isparenfn:{[ts;ctx] r:0; if[isp[ts@0;`lp]; br:blk[ts;`lp;`rp]; inner:br@0; rr:@[{ptrain[inner;ctx]};0;:]; if[(rr@0)=0; r:(0=#((rr@1)@1))]]; r}

lhsvar:{[t] $[((t@0)=`name); men t@1; qsrc t@1]}
assignstart:{[ts;ctx] r:0; if[((#ts)>1); if[((((ts@0)@0)=`name)|(((ts@0)@0)=`quad)); if[isp[ts@1;`assign]; r:1]; if[isp[ts@1;`lb]; br:blk[1_ts;`lb;`rb]; q:br@1; if[((#q)>0); if[isp[q@0;`assign]; r:1]]]]]; r}

rhsisfn:{[ts;ctx] $[(#ts)=0; 0; fnstart[ts;ctx]]}

/ assignment
pseq:{[ts;ctx] $[fnstart[ts;ctx]; pseq1[ts;ctx]; nul]}
pseq1:{[ts;ctx] r:@[{ptrain[x;ctx]};ts;:]; $[((r@0)=1); nul; $[(0=#((r@1)@1)); r@1; nul]]}
passign:{[ts;ctx] lhs:lhsvar[ts@0]; op:$[(ctx@0)=1;"::";":"]; r:nul; if[isp[ts@1;`assign]; rest0:2_ts; sq:pseq[rest0;ctx]; rsrc:nul; isf:0; if[nul~sq; rhs:pe[rest0;ctx]; rsrc:rhs@0; isf:0; r:((sx[("(";lhs;op;rsrc;")")]); rhs@1)]; if[~nul~sq; rsrc:sq@0; isf:1; r:((sx[("(";lhs;op;rsrc;")")]); kv 0#0)]; if[((ts@0)@0)=`name; ctx:setvar[ctx;(ts@0)@1;$[isf;`fn;`val]]]]; if[~isp[ts@1;`assign]; r:passignix[ts;ctx]]; r}

passignix:{[ts;ctx] lhs:lhsvar[ts@0]; op:$[(ctx@0)=1;"::";":"]; br:blk[1_ts;`lb;`rb]; idxs:splitby[br@0;`semi]; isrcs:kv 0#0; i:0; while[i<#idxs; isrcs:isrcs,(,(pe[idxs@i;ctx])@0); i+:1]; rest0:1_(br@1); rhs:pe[rest0;ctx]; if[((ts@0)@0)=`name; ctx:setvar[ctx;(ts@0)@1;$[rhsisfn[rest0;ctx];`fn;`val]]]; src:sx[("(";lhs;op;"setix[";lhs;";(";joins[";";isrcs];");";(rhs@0);"])")]; (src; rhs@1)}

/ expression starting with a function
inl1:{[f;e] $[(f~"fplus"); e; $[(f~"fminus"); sx[("(-(";e;"))")]; $[(f~"fdivide"); sx[("(%(";e;"))")]; $[(f~"ffloor"); sx[("(apfloor (";e;"))")]; $[(f~"fceil"); sx[("(apceil (";e;"))")]; $[(f~"fabs"); sx[("(abs (";e;"))")]; nul]]]]]]}
inl2:{[f;l;r] p1:sx[("(";l;")")]; p2:sx[("(";r;")")]; o:nul; if[f~"fplus"; o:sx[(p1;"+";p2)]]; if[f~"fminus"; o:sx[(p1;"-";p2)]]; if[f~"ftimes"; o:sx[(p1;"*";p2)]]; if[f~"fdivide"; o:sx[(p1;"%";p2)]]; if[f~"ffloor"; o:sx[(p1;"&";p2)]]; if[f~"fceil"; o:sx[(p1;"|";p2)]]; if[f~"flt"; o:sx[(p1;"<";p2)]]; if[f~"fgt"; o:sx[(p1;">";p2)]]; if[f~"feq"; o:sx[(p1;"=";p2)]]; o}
pefn:{[ts;ctx] r:pfn[ts;ctx]; f:r@0; rest:r@1; out:nul; if[(#rest)=0; out:(f;rest)]; if[(#rest)>0; e:pe[rest;ctx]; es:e@0; il:inl1[f;es]; if[nul~il; out:((sx[("ap1[";f;";";es;"]")]); e@1)]; if[~(nul~il); out:(il; e@1)]]; out}

/ expression starting with a value
peval:{[ts;ctx] r:pval[ts;ctx]; v:r@0; rest:r@1; out:nul; done:0; if[(#rest)=0; out:(v;rest); done:1]; if[~done; t:rest@0; if[iskv[t;`op;`jot]; if[((#rest)>1)&iskv[rest@1;`op;`dot]; fo:pfoperand[2_rest;ctx]; e:pe[fo@1;ctx]; out:((sx[("ap2[";"opouter[";(fo@0);"]";";";v;";";(e@0);"]")]); e@1); done:1]]; if[(~done)&((t@0)=`op); opv:t@1; h:$[(opv=`slash);"slashd";$[(opv=`slash1);"slash1d";$[(opv=`bslash);"bslashd";$[(opv=`bslash1);"bslash1d";""]]]]; if[~(h~""); e:pe[1_rest;ctx]; out:((sx[("(";h;"[";v;";";(e@0);"])")]); e@1); done:1]; if[h~""; '"SYNTAX ERROR"]]; if[~done; if[fnstart[rest;ctx]; fr:pfn[rest;ctx]; e:pe[fr@1;ctx]; es:e@0; il:inl2[fr@0;v;es]; if[nul~il; out:((sx[("ap2[";(fr@0);";";v;";";es;"]")]); e@1)]; if[~(nul~il); out:(il; e@1)]; done:1]; if[~done; '"SYNTAX ERROR"]]]; out}

/ ---------- value parsing (strand) ----------
numvecsrc:{[srcs] hasf:0; i:0; while[i<#srcs; s:srcs@i; if[("." in s)|("e" in s); hasf:1]; i+:1]; out:joins[" ";srcs]; if[hasf>0; o:kv 0#0; i:0; while[i<#srcs; s:srcs@i; if[~(("." in s)|("e" in s)); s:((-1)_s),".0"]; o:o,,s; i+:1]; out:joins[" ";o]]; out}
pval:{[ts;ctx] r:pprim[ts;ctx]; srcs:,(r@0); rest:r@1; allnum:(((ts@0)@0)=`num); go:1; while[(go)&((#rest)>0); isval:startsval[rest;ctx]; if[isval; if[~(((rest@0)@0)=`num); allnum:0]; r2:pprim[rest;ctx]; srcs:srcs,(,r2@0); rest:r2@1]; if[~isval; go:0]]; $[(#srcs)=1; ((srcs@0); rest); $[allnum; ((numvecsrc srcs); rest); ((sx[("(";joins[";";srcs];")")]); rest)]]}

startsval:{[ts;ctx] t:ts@0; k:t@0; $[(k=`num);1; $[(k=`str);1; $[(k=`quad); $[lkg[qsrc t@1];0;1]; $[(k=`name); $[isfname[t@1;ctx];0;1]; $[(isp[t;`lp]); $[isparenfn[ts;ctx];0;1]; $[(k=`spec); ((iskv[t;`spec;`zilde])|(iskv[t;`spec;`alpha])|(iskv[t;`spec;`omega])); 0]]]]]]}

pixpost:{[src;rest;ctx] go:1; while[(go)&((#rest)>0); if[isp[rest@0;`lb]; br:blk[rest;`lb;`rb]; parts:splitby[br@0;`semi]; isrcs:kv 0#0; j:0; while[j<#parts; if[((#(parts@j))>0); isrcs:isrcs,(,(pe[parts@j;ctx])@0)]; if[((#(parts@j))=0); isrcs:isrcs,(,"nul")]; j+:1]; argstr:"`ax"; j:0; while[j<#isrcs; argstr:argstr,";(",(isrcs@j),")"; j+:1]; src:sx[("ix[";src;";(";argstr;")]")]; rest:br@1]; if[(#rest)=0; go:0]; if[((#rest)>0); if[~isp[rest@0;`lb]; go:0]]]; (src;rest)}
pprim:{[ts;ctx] t:ts@0; k:t@0; v:t@1; r:nul; if[k=`num; r:((nfmt v);1_ts)]; if[k=`str; r:((escs v);1_ts)]; if[k=`name; r:((men v);1_ts)]; if[k=`quad; r:((qsrc v);1_ts)]; if[iskv[t;`spec;`zilde]; r:("emp";1_ts)]; if[iskv[t;`spec;`alpha]; r:((getspec[ctx;`alpha]);1_ts)]; if[iskv[t;`spec;`omega]; r:((getspec[ctx;`omega]);1_ts)]; if[isp[t;`lp]; r:pparenv[ts;ctx]]; if[isp[t;`lc]; r:pdfnpair[ts;ctx]]; if[nul~r; '"SYNTAX ERROR"]; pixpost[r@0;r@1;ctx]}

pparenv:{[ts;ctx] br:blk[ts;`lp;`rp]; inner:br@0; rest:br@1; e:pe[inner;ctx]; $[(#(e@1))=0; ((sx[("(";(e@0);")")]); rest); '"SYNTAX ERROR"]}

/ ---------- function unit parsing ----------
ptrain:{[ts;ctx] fs:kv 0#0; r:pfn[ts;ctx]; fs:fs,,r@0; rest:r@1; go:1; while[(go)&((#rest)>0); isf:fnstart[rest;ctx]; if[isf; r2:pfn[rest;ctx]; fs:fs,,r2@0; rest:r2@1]; if[~isf; go:0]]; $[(#fs)=1; (fs@0;rest); ((sx[("tralist[(";joins[";";fs];")]")]);rest)]}
pfn:{[ts;ctx] r:pfnbase[ts;ctx]; pfnops[r@0;r@1;ctx]}

pfnbase:{[ts;ctx] t:ts@0; k:t@0; v:t@1; r:nul; if[k=`fn; r:(("f",$v);1_ts)]; if[iskv[t;`spec;`nabla]; r:("self";1_ts)]; if[iskv[t;`spec;`alphaop]; r:("f";1_ts)]; if[iskv[t;`spec;`omegaop]; r:("g";1_ts)]; if[iskv[t;`spec;`nablaop]; r:("oop";1_ts)]; if[iskv[t;`op;`jot]; if[((#ts)>1); if[iskv[ts@1;`op;`dot]; r:obase[ts;ctx]]]]; if[k=`name; if[isfname[v;ctx]; r:((men v);1_ts)]]; if[k=`quad; if[lkg[qsrc v]; r:((qsrc v);1_ts)]]; if[isp[t;`lc]; r:pdfnpair[ts;ctx]]; if[isp[t;`lp]; r:pfparen[ts;ctx]]; if[nul~r; '"SYNTAX ERROR"]; r}

obase:{[ts;ctx] r2:pfoperand[2_ts;ctx]; ((sx[("opouter[";(r2@0);"]")]); r2@1)}

pfparen:{[ts;ctx] br:blk[ts;`lp;`rp]; inner:br@0; rest:br@1; r:ptrain[inner;ctx]; $[(#(r@1))=0; ((r@0); rest); '"SYNTAX ERROR"']}

pfnops:{[base;rest;ctx] go:1; while[(go)&((#rest)>0); t:rest@0; k:t@0; done:0; if[(~done)&iskv[t;`op;`each]; base:sx[("opeach[";base;"]")]; rest:1_rest; done:1]; if[(~done)&iskv[t;`op;`slash]; base:sx[("opred[";base;"]")]; rest:1_rest; done:1]; if[(~done)&iskv[t;`op;`slash1]; base:sx[("opred1[";base;"]")]; rest:1_rest; done:1]; if[(~done)&iskv[t;`op;`bslash]; base:sx[("opscan[";base;"]")]; rest:1_rest; done:1]; if[(~done)&iskv[t;`op;`bslash1]; base:sx[("opscan1[";base;"]")]; rest:1_rest; done:1]; if[(~done)&iskv[t;`op;`commute]; base:sx[("opcomm[";base;"]")]; rest:1_rest; done:1]; if[(~done)&iskv[t;`op;`dot]; r2:pfoperand[1_rest;ctx]; base:sx[("opinner[";base;";";(r2@0);"]")]; rest:r2@1; done:1]; if[(~done)&iskv[t;`op;`jot]; r2:pfoperand[1_rest;ctx]; base:sx[("opcompose[";base;";";(r2@0);"]")]; rest:r2@1; done:1]; if[(~done)&iskv[t;`op;`rank]; r2:pfoperand[1_rest;ctx]; base:sx[("oprank[";base;";";(r2@0);"]")]; rest:r2@1; done:1]; if[(~done)&iskv[t;`op;`powerop]; r2:pfoperand[1_rest;ctx]; base:sx[("oppow[";base;";";(r2@0);"]")]; rest:r2@1; done:1]; if[(~done)&iskv[t;`op;`key]; base:sx[("opkey[";base;"]")]; rest:1_rest; done:1]; if[(~done)&iskv[t;`op;`stencil]; r2:pfoperand[1_rest;ctx]; base:sx[("opstencil[";base;";";(r2@0);"]")]; rest:r2@1; done:1]; if[(~done)&iskv[t;`op;`variant]; r2:pfoperand[1_rest;ctx]; base:sx[("opvariant[";base;";";(r2@0);"]")]; rest:r2@1; done:1]; if[(~done)&isp[t;`lc]&(isdop[rest;ctx]); opd:blk[rest;`lc;`rc]; dy:scanhas[opd@0;`omegaop]; dopsrc:pdfnstart[opd@0;ctx;1]; if[dy; r2:pfoperand[opd@1;ctx]; base:sx[("doprun[";dopsrc;";";base;";";(r2@0);"]")]; rest:r2@1]; if[~dy; base:sx[("doprun[";dopsrc;";";base;";nopair]")]; rest:opd@1]; done:1]; if[(~done)&(k=`name); if[lkgop[men t@1]; gv:lkgv[men t@1]; dar:$[((4:gv)=0)&((#gv)>2); gv@2; 2]; if[dar=2; r2:pfoperand[1_rest;ctx]; base:sx[("doprun[";men t@1;";";base;";";(r2@0);"]")]; rest:r2@1]; if[dar=1; base:sx[("doprun[";men t@1;";";base;";nopair]")]; rest:1_rest]; done:1]]; if[(~done)&isp[t;`lb]; br:blk[rest;`lb;`rb]; rest2:br@1; if[(#rest2)=0; base:bapb[base;br@0;ctx]; rest:rest2; done:1]; if[(#rest2)>0; ax:paxis[br@0;ctx]; base:sx[("opaxis[";base;";";ax;"]")]; rest:rest2; done:1]]; if[~done; go:0]]; (base;rest)}

isdop:{[ts;ctx] r:0; if[((#ts)>0); if[isp[ts@0;`lc]; br:blk[ts;`lc;`rc]; r:scanhas[br@0;`alphaop]|scanhas[br@0;`omegaop]]]; r}

poprim:{[ts;ctx] $[((ts@0)@0)=`num; pnums[ts;ctx]; pprim[ts;ctx]]}
pnums:{[ts;ctx] srcs:kv 0#0; rest:ts; go:1; while[(go)&((#rest)>0); t:rest@0; if[(t@0)=`num; srcs:srcs,(,(nfmt t@1)); rest:1_rest]; if[~((t@0)=`num); go:0]]; $[((#srcs)=1); ((srcs@0);rest); ((sx[("(";joins[";";srcs];")")]);rest)]}
pfoperand:{[ts;ctx] $[(#ts)=0; '"SYNTAX ERROR"'; 0]; $[fnstart[ts;ctx]; pfn[ts;ctx]; poprim[ts;ctx]]}

bapb:{[base;inner;ctx] parts:splitby[inner;`semi]; srcs:kv 0#0; i:0; while[i<#parts; srcs:srcs,,\,(pe[parts@i;ctx])@0; i+:1]; sx[("bap[";base;";(";joins[";";srcs];")]")]}

paxis:{[inner;ctx] (pe[inner;ctx])@0}

/ ---------- dfn compilation ----------
scanhas:{[ts;sym] d:0; i:0; n:#ts; hit:0; while[i<n; t:ts@i; if[isp[t;`lc]; d+:1]; if[isp[t;`rc]; d-:1]; if[d=0; if[(t@0)=`spec; if[(t@1)=sym; hit:1]]]; i+:1]; hit}

pdfnpair:{[ts;ctx] br:blk[ts;`lc;`rc]; inner:br@0; rest:br@1; ((sx[("(";pdfnstart[inner;ctx;0];")")]); rest)}

/ op=0: function dfn -> pair source ; op=1: operator dfn -> (`dop;lambda;arity) source
pdfnstart:{[inner;ctx;op] pushlv[]; r:@[{pdfncore[inner;ctx;op]};0;:]; poplv[]; $[((r@0)=1); ' (r@1); r@1]}
pdfncore:{[inner;ctx;op] $[op=1; pdfndop[inner;ctx]; $[(scanhas[inner;`alphaop])|(scanhas[inner;`omegaop]); pdfndop[inner;ctx]; pdfndplain[inner;ctx]]]}

pdfndplain:{[inner;ctx] hnabla:scanhas[inner;`nabla]; halpha:scanhas[inner;`alpha]; had:hasaldef[splitcls inner]; cdm:setspec[ctx;`omega;"x"]; cdd:setspec[ctx;`omega;"y"]; cdd:setspec[cdd;`alpha;"x"]; cdd:setspec[cdd;`nabla;"self"]; cdm:setspec[cdm;`nabla;"self"]; mbody:$[(halpha)&(~had); sx[("'";escs "VALUE ERROR")]; pdfnbody[inner;cdm;0]]; dbody:pdfnbody[inner;cdd;1]; msrc:sx[("{[x]";mbody;"}")]; dsrc:sx[("{[x;y]";dbody;"}")]; $[hnabla; sx[("({self:(0;0); m:";msrc;"; d:";dsrc;"; self[0]:m; self[1]:d; self} 0)")]; sx[("(";msrc;";";dsrc;")")]]}

pdfndop:{[inner;ctx] ar:1+$[scanhas[inner;`omegaop];1;0]; hnabla:scanhas[inner;`nabla]; halpha:scanhas[inner;`alpha]; had:hasaldef[splitcls inner]; base:setspec[ctx;`alphaop;"f"]; base:setspec[base;`omegaop;"g"]; base:setspec[base;`nabla;"self"]; cdm:setspec[base;`omega;"x"]; cdd:setspec[base;`omega;"y"]; cdd:setspec[cdd;`alpha;"x"]; mbody:$[(halpha)&(~had); sx[("'";escs "VALUE ERROR")]; pdfnbody[inner;cdm;0]]; dbody:pdfnbody[inner;cdd;1]; msrc:sx[("{[x]";mbody;"}")]; dsrc:sx[("{[x;y]";dbody;"}")]; oplam:$[hnabla; sx[("{[f;g] self:(0;0); m:";msrc;"; d:";dsrc;"; self[0]:m; self[1]:d; (m;d)}")]; sx[("{[f;g] m:";msrc;"; d:";dsrc;"; (m;d)}")]]; sx[("(`dop;";oplam;";";$ar;")")]}

/ compile one plain statement; returns source string (rest must be empty)
pstmt:{[ts;ctx] r:$[assignstart[ts;ctx]; passign[ts;ctx]; pe[ts;ctx]]; $[(#(r@1))=0; r@0; '"SYNTAX ERROR"]}

/ compile dfn body (clauses separated by diamond/newline)
/ dy=0 monadic body, dy=1 dyadic body. Standard dfn order: assignments and
/ guards interleave; the first unguarded expression returns immediately.
/ ⍺←expr binds the default left argument only in the monadic body.
aldefstart:{[ts] $[((#ts)>1); iskv[ts@0;`spec;`alpha]&isp[ts@1;`assign]; 0]}
isdspstart:{[ts] $[((#ts)>0); iskv[ts@0;`fn;`display]; 0]}
splitcls:{[inner] cls0:splitby[inner;`diamond]; cls:kv 0#0; i:0; while[i<#cls0; if[((#(cls0@i))>0); cls:cls,,cls0@i]; i+:1]; cls}
hasaldef:{[cls] r:0; i:0; while[i<#cls; if[aldefstart[cls@i]; r:1]; i+:1]; r}
adbind:{[cl;ctx] r:pe[2_cl;ctx]; $[((#(r@1))=0); sx[("(ad:";(r@0);")")]; '"SYNTAX ERROR"]}
pgrd:{[parts;ctx] c0:pe[parts@0;ctx]; $[((#(c0@1))=0); 0; '"SYNTAX ERROR"]; v0:pe[parts@1;ctx]; $[((#(v0@1))=0); 0; '"SYNTAX ERROR"]; sx[("if[gcond[";(c0@0);"]; :";(v0@0);"]")]}
pdfnbody:{[inner;ctx;dy] cls:splitcls inner; n:#cls; $[(n=0); "0j"; pdfnwalk[cls;n;ctx;dy]]}
pdfnwalk:{[cls;n;ctx;dy] st:kv 0#0; res:""; hasg:0; go:1; i:0; while[(i<n)&go; cl:cls@i; parts:splitby[cl;`colon]; ad:aldefstart[cl]; if[go&ad; if[dy=0; src:adbind[cl;ctx]; st:st,,src; ctx:setspec[ctx;`alpha;"ad"]]; if[dy=1; tmp:adbind[cl;ctx]]; i+:1]; if[go&(~ad); isa:assignstart[cl;ctx]; dsp:isdspstart[cl]; if[isa; src:pstmt[cl;ctx]; st:st,,src; i+:1]; if[dsp; src:pstmt[cl;ctx]; st:st,,src; i+:1]; if[(~isa)&(~dsp); if[(#parts)>1; src:pgrd[parts;ctx]; st:st,,src; hasg:1; i+:1]; if[(#parts)=1; res:pstmt[cl;ctx]; go:0; i+:1]]]]; if[go; if[hasg; res:sx[("'";escs "DOMAIN ERROR")]]; if[~hasg; if[(#st)>0; res:st@((#st)-1); st:(-1)_st]; if[(#st)=0; if[res~""; res:"0j"]]]]; out:res; if[(#st)>0; out:sx[((joins[";";st]);";";res)]]; out}
