/ HKEX matching engine benchmark (in-process, gk \t timing in ms).
/ Run from repository root:
/   ../gk/gk -q examples/k/hkex_matching_bench.k
/ Workloads:
/   inserts : limit bids below the best ask (BidCond1 -> AddBid)
/   matches : crossing bids at the best ask, 20 qty each (BidCond2 ->
/             MatchBidAtAsk -> AddTradeRow + ReduceBook)
/ Each run resets the books via InitBooks and seeds one huge resting
/ ask (3 @ 100).  The bid book starts empty; in the match workload every
/ bid fills completely, so later orders exercise the empty-counterparty
/ NominalPrice path against the growing trade book.
fp:.z.filepath
pli:0; i:0; while[i<#fp; if[(fp@i)="/"; pli:i]; i+:1]
d1:$[pli>0; pli#fp; $[((#fp)>0)&((fp@0)="/"); "/"; "."]]
pli:0; i:0; while[i<#d1; if[(d1@i)="/"; pli:i]; i+:1]
root:$[pli>0; pli#d1; $[((#d1)>0)&((d1@0)="/"); "/"; "."]]
root:$[(root~"/"); ""; root]
pli:0; i:0; while[i<#root; if[(root@i)="/"; pli:i]; i+:1]
root:$[pli>0; pli#root; $[((#root)>0)&((root@0)="/"); "/"; "."]]
root:$[(root~"/"); ""; root]
. "\\l ",(root,"/load.k")
.k.gkapl.loadlib["gkapldb"]

pr:{[s] "" 0: s,"\n"}
eng:6:(root,"/examples/gkapl/hkex_matching.gkapl")
r:gkapl.runstr[eng]

defs:"SeedBook←{\n"
defs:defs,"  r←InitBooks ⍬\n"
defs:defs,"  t←gdb_get 'askbook'\n"
defs:defs,"  t←t gdb_ins (1 1 3 2 1 100.0 1000000000)\n"
defs:defs,"  z←'askbook' gdb_set t\n"
defs:defs,"  0\n"
defs:defs,"}\n"
defs:defs,"ChunkIns←{\n"
defs:defs,"  i←⍵\n"
defs:defs,"  (i>⍺): 0\n"
defs:defs,"  z←MatchOrder (1000+i),i,3,1,1,99.0,10\n"
defs:defs,"  ⍺ ∇ i+1\n"
defs:defs,"}\n"
defs:defs,"OuterIns←{\n"
defs:defs,"  b←⍵\n"
defs:defs,"  (b>N): 0\n"
defs:defs,"  s←((b+C-1)⌊N) ChunkIns b\n"
defs:defs,"  s+∇ b+C\n"
defs:defs,"}\n"
defs:defs,"RunInserts←{\n"
defs:defs,"  r←SeedBook ⍬\n"
defs:defs,"  OuterIns 1\n"
defs:defs,"}\n"
defs:defs,"ChunkMatch←{\n"
defs:defs,"  i←⍵\n"
defs:defs,"  (i>⍺): 0\n"
defs:defs,"  z←MatchOrder (1000+i),i,3,1,1,100.0,20\n"
defs:defs,"  ⍺ ∇ i+1\n"
defs:defs,"}\n"
defs:defs,"OuterMatch←{\n"
defs:defs,"  b←⍵\n"
defs:defs,"  (b>N): 0\n"
defs:defs,"  s←((b+C-1)⌊N) ChunkMatch b\n"
defs:defs,"  s+∇ b+C\n"
defs:defs,"}\n"
defs:defs,"RunMatches←{\n"
defs:defs,"  r←SeedBook ⍬\n"
defs:defs,"  OuterMatch 1\n"
defs:defs,"}\n"

r:gkapl.runstr[defs,"\n"]
if[#r; pr["defs error: ",r]]
r:gkapl.runstr["C←20\n"]

setn:{[n] gkapl.runstr["N←",($n),"\n"]; nul}
ins:{[] gkapl.runstr["RunInserts ⍬\n"]}
mat:{[] gkapl.runstr["RunMatches ⍬\n"]}

pr["inserts 100"]
setn[100]
\t r:ins[]
\t r:ins[]
\t r:ins[]
pr["inserts 400"]
setn[400]
\t r:ins[]
\t r:ins[]
\t r:ins[]
pr["inserts 800"]
setn[800]
\t r:ins[]
\t r:ins[]
\t r:ins[]
pr["inserts 1600"]
setn[1600]
\t r:ins[]
\t r:ins[]
\t r:ins[]
rb:gkapl.runstr["'inserts bid rows: ',⍕≢(gdb_get 'bidbook')['oid']\n"]
pr[rb]
pr["matches 100"]
setn[100]
\t r:mat[]
\t r:mat[]
\t r:mat[]
pr["matches 400"]
setn[400]
\t r:mat[]
\t r:mat[]
\t r:mat[]
pr["matches 800"]
setn[800]
\t r:mat[]
\t r:mat[]
\t r:mat[]
pr["matches 1600"]
setn[1600]
\t r:mat[]
\t r:mat[]
\t r:mat[]
r:gkapl.runstr["'trades: ',⍕≢(gdb_get 'tradebook')['tid']\n"]
pr[r]
