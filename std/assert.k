/ native assert: J-style assert with optional left message argument.
/ Exposed both as ⎕assert and as the APL alias assert (Vassert).
Qassert::({[x]if[1; if[(0=+/0=,/x); :emp]; :(' ("assertion failure"))]}; {[m;x]if[1; if[(0=+/0=,/x); :emp]; :(' (cvec m))]})
Vassert::Qassert
