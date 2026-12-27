cs5:kv 0#0
/  ---- key ----
cs5:cs5,,("key_monadic_count";"{≢⍵}⌸'mississippi'";"1 4 4 2")
cs5:cs5,,("key_monadic_idxsum";"{+/⍵}⌸'abac'";"2 1 3")
cs5:cs5,,("key_dyadic_sum";"'abac' {+/⍵}⌸ 10 20 30 40";"40 20 40")
cs5:cs5,,("key_shape";"⍴{⍺,≢⍵}⌸'mississippi'";"4 2")
/  ---- stencil ----
cs5:cs5,,("stencil_sum";"{+/,⍵}⌺3 3⊢3 3⍴⍳9";"8 15 12\n21 36 27\n20 33 24\n")
cs5:cs5,,("stencil_identity";"{⍵}⌺3 ⍳4";"0 0 1\n0 1 2\n1 2 3\n2 3 0\n")
cs5:cs5,,("stencil_pads";"{⍺}⌺3 ⍳3";"1 0 ¯1")
cs5:cs5,,("stencil_move";"{⍺}⌺(2 1⍴3 2) ⍳8";"1 0 0 0")
cs5:cs5,,("stencil_fill";"{+/⍵=' '}⌺3⊢'abc'";"1 0 1")
cs5:cs5,,("stencil_r2_move";"{+/,⍵}⌺(2 2⍴3 3 2 2)⊢3 3⍴⍳9";"8 12\n20 24\n")
cs5:cs5,,("variant_func";"2 (+⍠('foo' 1)) 3";"5")
/  ---- power function operand / inverse ----
cs5:cs5,,("pow_inv_scan";"(+\\⍣¯1) 1 3 6 10";"1 2 3 4")
cs5:cs5,,("pow_inv_negate";"(-⍣¯1) 5";"¯5")
cs5:cs5,,("pow_inv_recip";"÷⍣¯1⊢4";"0.25")
cs5:cs5,,("pow_inv_atop";"(-∘-)⍣¯1⊢5";"5")
cs5:cs5,,("pow_inv_dyadic_add";"5 (+⍣¯1) 12";"7")
cs5:cs5,,("pow_inv_dyadic_mul";"5 (×⍣¯1) 20";"4")
cs5:cs5,,("pow_inv_dyadic_sub";"5 (-⍣¯1) 12";"¯7")
cs5:cs5,,("pow_inv_dyadic_div";"5 (÷⍣¯1) 20";"0.25")
cs5:cs5,,("pow_inv_transpose";"(⍉⍣¯1) 2 3⍴⍳6";"0 3\n1 4\n2 5")
cs5:cs5,,("pow_inv_neq_scan";"(≠\\⍣¯1) 1 0 1";"1 1 0")
cs5:cs5,,("pow_inv_each_no_collision";"p←(+¨) 1 2 3⋄q←(-¨⍣¯1) 1 2 3⋄q";"¯1 ¯2 ¯3")
cs5:cs5,,("pow_func_operand";"{⍵+1}⍣{⍺>10} 0";"11")
cs5:cs5,,("pow_func_operand2";"{⍵+1}⍣{⍺>4} 0";"5")
/  ---- Agh forks and inline trains ----
cs5:cs5,,("agh_replicate";"(2 / ⍳) 3";"0 0 1 1 2 2")
cs5:cs5,,("agh_pos";"(1 = ×) 13.4";"1")
cs5:cs5,,("agh_neg";"(1 = ×) ¯73.42";"0")
cs5:cs5,,("agh_assign";"f←1 = ×\nf ¯5";"0")
cs5:cs5,,("inline_train_mean";"+/÷≢ 1 2 3";"2")
cs5:cs5,,("inline_train_fork";"-+÷ 4";"¯3.75")
/  ---- rectangular domino ----
cs5:cs5,,("domino_vec";"⌹3 4";"0.12 0.16")
cs5:cs5,,("domino_scalar_solve";"2⌹4";"0.5")
cs5:cs5,,("domino_pinv";"⌊0.5+100×⌹4 2⍴1 2 3 4 5 6 7 8";"¯100 ¯50 0 50\n85 45 5 ¯35\n")
cs5:cs5,,("domino_lstsq";"⌊0.5+1000×1 2 3 4⌹4 2⍴1 2 3 4 5 6 7 8";"0 500")
/  ---- branch arrow ----
cs5:cs5,,("branch_return";"f←{\n ⍵>0:→0\n ⍵+10\n}\nf 5\nf ¯2";"5\n8\n")
cs5:cs5,,("branch_label";"g←{\n →(⍵>0)/L1\n ⍵+10\nL1:\n ⍵+100\n}\ng 5";"105")
cs5:cs5,,("branch_fallthrough";"h←{\n x←⍵+1\n →(x>10)/DONE\n x←x×2\nDONE:\n x\n}\nh 1\nh 20";"4\n21\n")
cs5:cs5,,("branch_loop";"l←{\n s←0\n i←⍵\nL:\n s←s+i\n i←i-1\n (i>0):→L\n s\n}\nl 5";"15")
/ ---- bug regressions: dfn locals, conformability, axes, indexing, match ----
cs5:cs5,,("dfn_local_no_leak";"f←{qdfnlocal←⍵+1 ⋄ qdfnlocal×2}\nf 3\nqdfnlocal";"8\nVALUE ERROR\n")
cs5:cs5,,("dfn_local_shadow";"qdfnshadow←5\nf←{qdfnshadow←⍵+1 ⋄ qdfnshadow×2}\nf 3\nqdfnshadow";"8\n5\n")
cs5:cs5,,("shape_rank_error";"(2 2⍴⍳4)+(2 2 2⍴⍳8)";"RANK ERROR")
cs5:cs5,,("shape_length_error";"(2 2⍴⍳4)+(2 3⍴⍳6)";"LENGTH ERROR")
cs5:cs5,,("axis_reverse_oob";"⌽[3]2 3⍴⍳6";"AXIS ERROR")
cs5:cs5,,("axis_reverse_first";"⌽[0]2 3⍴⍳6";"3 4 5\n0 1 2\n")
cs5:cs5,,("axis_rotate_oob";"1⌽[2]2 3⍴⍳6";"AXIS ERROR")
cs5:cs5,,("index_assign_matrix";"m←2 3⍴⍳6\nm[1;2]←99\nm";"0 1 2\n3 4 99\n")
cs5:cs5,,("index_assign_col";"m←2 3⍴⍳6\nm[;2]←99\nm";"0 1 99\n3 4 99\n")
cs5:cs5,,("member_scalar_num";"1∊1 2 3";"1")
cs5:cs5,,("member_scalar_char";"'b'∊'abc'";"1")
cs5:cs5,,("factorial_overflow";"!21";"DOMAIN ERROR")
cs5:cs5,,("domino_singular";"⌹2 2⍴1 2 2 4";"DOMAIN ERROR")
cs5:cs5,,("match_int_real";"1≡1.0";"1")
cs5:cs5,,("match_int_real_vec";"1 2≡1.0 2.0";"1")
cs5:cs5,,("notmatch_int_real";"1≢1.0";"0")
/ ---- runtime name resolution (function vs array) ----
cs5:cs5,,("name_self_recursion";"fact←{⍵≤1:1 ⋄ ⍵×fact ⍵-1}\nfact 5";"120")
cs5:cs5,,("name_mutual_recursion";"ev←{od ⍵+1}\nod←{⍵×2}\nev 4\nod 4";"10\n8\n")
cs5:cs5,,("name_forward_call";"f←{g ⍵}\ng←{⍵+1}\nf 5";"6")
cs5:cs5,,("name_retarget_type";"g←5\nf←{g+⍵}\nf 1\ng←{⍵×3}\nf 1";"6\n3\n")
cs5:cs5,,("name_operator_forward";"f←{+op ⍵}\nop←{⍺⍺/⍵}\nf 1 2 3";"6")
cs5:cs5,,("name_closure_retarget";"g←5\nmake←{f←{g+⍵} ⋄ f}\nh←make 0\nh 1\ng←{⍵×3}\nh 1";"6\n3\n")
cs5:cs5,,("name_undefined";"f←{zznotdef ⍵}\nf 2";"VALUE ERROR")
cs5:cs5,,("bracket_call_rhs_value";"g←{1 2 3}\nh←g[0]\n1+h[0]";"2")
cs5:cs5,,("bracket_call_local_value";"g←{1 2 3}\nf←{h←g[0] ⋄ 1+h[0]}\nf 0";"2")
/ ---- monadic not ----
cs5:cs5,,("not_bool";"∼ 0 1 0";"1 0 1")
cs5:cs5,,("not_nonzero";"~2";"0")
cs5:cs5,,("not_empty";"0=≢∼⍬";"1")
cs5:cs5,,("not_nested";"∼ (1 0)(0 1)";"0 1\n1 0\n")

/ ---- jot (∘): compose/Beside and Bind ----
cs5:cs5,,("jot_compose_monadic";"(-∘-) 5";"5")
cs5:cs5,,("jot_compose_dyadic";"10 (-∘+) 3";"7")
cs5:cs5,,("jot_compose_vec";"f←+/∘⍳\nf 5";"10")
cs5:cs5,,("jot_bind_left";"double←2∘×\ndouble 5";"10")
cs5:cs5,,("jot_bind_left_vec";"2∘× 1 2 3";"2 4 6")
cs5:cs5,,("jot_bind_right";"inc←+∘1\ninc 5";"6")
cs5:cs5,,("jot_bind_right_sqrt";"(*∘0.5) 4 16 25";"2 4 5")
cs5:cs5,,("jot_bind_reshape";"2 2∘⍴ 'AB'";"AB\nAB\n")
cs5:cs5,,("jot_bind_each";"2∘×¨ 1 2 3";"2 4 6")
cs5:cs5,,("jot_bind_dyadic_error";"double←2∘×\n2 double 5";"VALENCE ERROR")
/ ---- ragged display, overflow, unclosed strings, eager dfn syntax, local recursion ----
cs5:cs5,,("ragged_display";"n←(1 2)(3 4 5)\nn";"1 2\n3 4 5\n")
cs5:cs5,,("ragged_index";"n←(1 2)(3 4 5)\nn[1]";"3 4 5")
cs5:cs5,,("overflow_promote";"9223372036854775807+1";"DOMAIN ERROR")
cs5:cs5,,("overflow_promote_twice";"9223372036854775807+1+1";"DOMAIN ERROR")
cs5:cs5,,("int_max_literal";"9223372036854775807";"9223372036854775807")
cs5:cs5,,("int_min_literal";"¯9223372036854775808";"¯9223372036854775808")
cs5:cs5,,("int_max_eq_neighbor";"9223372036854775807=9223372036854775806";"0")
cs5:cs5,,("int_exact_add";"9223372036854775806+1";"9223372036854775807")
cs5:cs5,,("int_exact_add_sub";"(9223372036854775806+1)-9223372036854775806";"1")
cs5:cs5,,("int_exact_reduce";"+/9223372036854775806 1";"9223372036854775807")
cs5:cs5,,("int_exact_scan";"+\\9223372036854775806 1";"9223372036854775806 9223372036854775807")
cs5:cs5,,("int_exact_product";"×/9223372036854775806 1";"9223372036854775806")
cs5:cs5,,("int_overflow_literal";"9223372036854775808";"DOMAIN ERROR")
cs5:cs5,,("int_overflow_min";"¯9223372036854775809";"DOMAIN ERROR")
cs5:cs5,,("int_overflow_reduce";"+/9223372036854775807 1";"DOMAIN ERROR")
cs5:cs5,,("int_overflow_scan";"+\\9223372036854775807 1";"DOMAIN ERROR")
cs5:cs5,,("int_overflow_mul";"9223372036854775807×2";"DOMAIN ERROR")
cs5:cs5,,("int_overflow_neg";"-¯9223372036854775808";"DOMAIN ERROR")
cs5:cs5,,("int_overflow_abs";"|¯9223372036854775808";"DOMAIN ERROR")
cs5:cs5,,("dfn_display_source";"f←{⍵+1}\nf";"{⍵+1}")
cs5:cs5,,("dfn_display_quad_source";"g←{⎕←1}\ng";"{⎕←1}")
cs5:cs5,,("dfn_paren_result_apply";"mkf←{{⍵+1}}\n(mkf 0) 5";"6")
cs5:cs5,,("dfn_mutual_local_recursion";"f←{a←{⍵≤0:0 ⋄ 1+b ⍵-1} ⋄ b←{⍵≤0:0 ⋄ 1+a ⍵-1} ⋄ a ⍵}\nf 5";"5")
cs5:cs5,,("recursive_local_eval_order";"{n←⍵ ⋄ ⍵≤1:1 ⋄ n×∇⍵-1} 5";"120")
cs5:cs5,,("recursive_local_eval_order_rev";"{n←⍵ ⋄ ⍵≤1:1 ⋄ (∇⍵-1)×n} 5";"120")
cs5:cs5,,("recursive_local_no_global_leak";"n←99\n{n←⍵ ⋄ ⍵≤1:n ⋄ n+∇⍵-1} 3\nn";"6\n99")
cs5:cs5,,("unclosed_string";"'abc";"SYNTAX ERROR")
cs5:cs5,,("lazy_dfn_syntax";"f←{1+}\n2+2";"SYNTAX ERROR")
cs5:cs5,,("local_fn_name_recursion";"f←{lr←{⍵≤0:0 ⋄ 1+lr ⍵-1} ⋄ lr ⍵}\nf 5";"5")
/ ---- label with inline statement, branch target ----
cs5:cs5,,("branch_label_inline";"f←{\n L1: x←⍵+1\n x\n}\nf 3";"4")
cs5:cs5,,("branch_label_loop";"f←{\n x←0\n L1: x←x+1\n (x<⍵):→L1\n x\n}\nf 3";"3")
/ ---- modified / multiple / destructuring assignment ----
cs5:cs5,,("multi_assign_flat";"(a b c)←10 20 30\na b c";"10 20 30")
cs5:cs5,,("multi_assign_unparen";"a b c←1 2 3\na+b+c";"6")
cs5:cs5,,("multi_assign_scalar";"(a b)←7\na b";"7 7")
cs5:cs5,,("multi_assign_nested";"(p q)(r s)←(1 2)(3 4)\np q r s";"1 2 3 4")
cs5:cs5,,("multi_assign_box";"(u v)←⊂1 2\nu\nv";"1 2\n1 2")
cs5:cs5,,("multi_assign_underscore";"(a b c)(d e)←(1 2 3)(4 5)\na+d";"5")
cs5:cs5,,("mod_assign_add";"x←10\nx+←5\nx";"15")
cs5:cs5,,("mod_assign_commute";"v←1 2 3\nv⌽⍨←1\nv";"2 3 1")
cs5:cs5,,("mod_assign_pass";"x←10\nx×←2\nx";"20")
cs5:cs5,,("mod_assign_multi";"d←1 2\nk←3 4\n(d k)+←10 20\nd\nk";"11 12\n23 24")
cs5:cs5,,("mod_assign_indexed";"v←1 2 3 4\nv[1 3]×←10 2\nv";"1 20 3 8")
cs5:cs5,,("mod_assign_indexed_dup";"v←1 2 3\nv[1 1]×←10 2\nv";"1 40 3")
cs5:cs5,,("mod_assign_local";"f←{x←10 ⋄ x+←5 ⋄ x}\nf 0";"15")
cs5:cs5,,("mod_assign_expr_pass";"x←10\n(x+←5)+1\nx";"6\n15")
cs5:cs5,,("local_value_fnstart";"f←{n←0⍴⍨3 ⋄ n←⍳≢n ⋄ n}\nf 0";"0 1 2")
/ ---- At (@) ----
cs5:cs5,,("at_array_index";"10 20@2 4⍳5";"0 1 10 3 20")
cs5:cs5,,("at_func_index";"÷@2 4⍳5";"0 1 0.5 3 0.25")
cs5:cs5,,("at_reverse";"⌽@2 4⍳5";"0 1 4 3 2")
cs5:cs5,,("at_mask_fn";"0@(2∘|)⍳5";"0 0 2 0 4")
cs5:cs5,,("at_dyadic";"2(⊣@2 4)⍳5";"0 1 2 3 2")
cs5:cs5,,("at_mod_commute";"m←0 1 0 1\nk←1 2 3 4\nc←10 20 30 40\nk c(⊣@(⍸m))⍨←2 '?'\nk\nc";"1 2 3 2\n10 ? 30 ?")
/ ---- Over (⍥) ----
cs5:cs5,,("over_dyadic";"1+⍥- 5";"¯6")
cs5:cs5,,("over_monadic";"-⍥- 5";"5")
cs5:cs5,,("over_bound";"f←+⍥-\n2 f 10";"¯12")
/ ---- GNU APL partition (dyadic ⊂) ----
cs5:cs5,,("partition_bool";"v←1 1 0 1⊂'abcd'\n≢v\nv[0]\nv[1]";"2\nab\nd")
cs5:cs5,,("partition_commute";"v←'abcd'⊂⍨1 1 0 1\n≢v\nv[1]";"2\nd")
cs5:cs5,,("partition_scalar_mask";"v←1⊂'abc'\n≢v\nv[0]";"1\nabc")
cs5:cs5,,("partition_zeros";"v←0 0 1 0 0 1 0⊂'abcdefg'\n≢v\nv[0]\nv[1]";"2\nc\nf")
cs5:cs5,,("partition_increasing";"v←1 1 1 2 2 3 3 3⊂'NOWISTHE'\n≢v\nv[1]";"3\nIS")
/ ---- expand and dyadic left/right ----
cs5:cs5,,("expand_char";"1 0 1\\'ab'";"a b")
cs5:cs5,,("expand_num";"1 0 1⍀1 2";"1 0 2")
cs5:cs5,,("left_dyadic";"2⊣3";"2")
cs5:cs5,,("right_dyadic";"2⊢3";"3")
/ ---- rank-N primitives, dyadic format/grade, expand, rotate ----
cs5:cs5,,("expand_matrix_shape";"⍴1 0 1\\2 2⍴10 20 30 40";"2 3")
cs5:cs5,,("expand_matrix";"1 0 1\\2 2⍴10 20 30 40";"10 0 20\n30 0 40")
cs5:cs5,,("expand_first_shape";"⍴1 0 1⍀2 2⍴10 20 30 40";"3 2")
cs5:cs5,,("expand_char_fill";"(1 0 1⍀2 2⍴'abcd')≡3 2⍴'ab  cd'";"1")
cs5:cs5,,("expand_bad_mask";"2 0 1\\1 2 3";"DOMAIN ERROR")
cs5:cs5,,("expand_bad_length";"1 0 1\\1 2 3";"LENGTH ERROR")
cs5:cs5,,("fmt2_prec";"(2⍕3.14159)≡' 3.14'";"1")
cs5:cs5,,("fmt2_width";"(8 2⍕3.14159)≡'    3.14'";"1")
cs5:cs5,,("fmt2_neg";"(2⍕¯3.14)≡' ¯3.14'";"1")
cs5:cs5,,("fmt2_matrix";"(4 2⍕2 2⍴1.234 5.678 9.011 2.345)≡2 9⍴'1.23 5.689.01 2.35'";"1")
cs5:cs5,,("fmt2_overflow";"3 2⍕123.456";"DOMAIN ERROR")
cs5:cs5,,("grade2_asc";"'abc'⍋'cbac'";"2 1 0 3")
cs5:cs5,,("grade2_desc";"'abc'⍒'cbac'";"0 3 1 2")
cs5:cs5,,("grade2_missing";"'abc'⍋'d'";"0")
cs5:cs5,,("grade2_matrix";"'abc'⍋3 2⍴'cbacba'";"1 2 0")
cs5:cs5,,("grade2_numeric_domain";"10 20⍋20 10";"DOMAIN ERROR")
cs5:cs5,,("rank_frame_len";"(2 3⍴⍳6)+⍤1(3 2⍴⍳6)";"LENGTH ERROR")
cs5:cs5,,("rank_frame_rank";"(2 3⍴⍳6)+⍤0 1(3 2⍴⍳6)";"RANK ERROR")
cs5:cs5,,("rotate_array_left";"1 2⌽2 3⍴⍳6";"1 2 0\n5 3 4")
cs5:cs5,,("rotate_array_first";"1 2 3⊖2 3⍴⍳6";"3 1 5\n0 4 2")
cs5:cs5,,("rotate_rank3_shape";"⍴1⌽3 2 2⍴⍳12";"3 2 2")
cs5:cs5,,("rotate_array_rank";"1 2⌽2 3 4⍴⍳24";"RANK ERROR")
cs5:cs5,,("take_rank3";"1 2 3↑2 3 4⍴⍳24";"0 1 2\n4 5 6")
cs5:cs5,,("take_rank3_pad";"⍴3 2 1↑2 3 4⍴⍳24";"3 2 1")
cs5:cs5,,("take_scalar_matrix";"3↑2 3⍴⍳6";"0 1 2\n3 4 5\n0 0 0")
cs5:cs5,,("take_scalar_right";"2 2↑5";"5 0\n0 0")
cs5:cs5,,("drop_rank3";"1 1 1↓2 3 4⍴⍳24";"17 18 19\n21 22 23")
cs5:cs5,,("lam_rank3_shape";"⍴(2 3 4⍴⍳24)⍪(1 3 4⍴24+⍳12)";"3 3 4")
cs5:cs5,,("lam_rank3_elem";"z←(2 3 4⍴⍳24)⍪(1 3 4⍴24+⍳12)\nz[2;0;0]";"24")
cs5:cs5,,("ix_rank3_single";"x←2 3 4⍴⍳24\n⍴x[1]";"3 4")
cs5:cs5,,("ix_rank3_multi";"x←2 3 4⍴⍳24\nx[1;2;3]";"23")
cs5:cs5,,("ix_rank3_elide";"x←2 3 4⍴⍳24\nx[;1;2]";"6 18")
cs5:cs5,,("ix_rank3_vec";"x←2 3 4⍴⍳24\n⍴x[0 1;2]";"2 4")
cs5:cs5,,("setix_rank3_scalar";"x←2 3 4⍴⍳24\nx[1;2;3]←99\nx[1;2;3]";"99")
cs5:cs5,,("setix_rank3_broadcast";"x←2 3 4⍴⍳24\nx[0;;1]←100\nx[0;;1]";"100 100 100")
cs5:cs5,,("setix_rank3_slice";"x←2 3 4⍴⍳24\nx[;1;]←0\n+/x[1;1;]";"0")
cs5:cs5,,("setix_rank3_length";"x←2 3 4⍴⍳24\nx[0;;1]←1 2";"LENGTH ERROR")
cs5:cs5,,("inner_rank3_shape";"⍴(2 2 2⍴⍳8)+.×2 2⍴1 2 3 4";"2 2 2")
cs5:cs5,,("inner_rank3_elem";"((2 2 2⍴⍳8)+.×2 2⍴1 2 3 4)[1;1;1]";"40")
cs5:cs5,,("inner_vec_rank3_shape";"⍴1 2+.×2 2 2⍴⍳8";"2 2")
cs5:cs5,,("inner_scalar";"2+.×3 4";"14")
cs5:cs5,,("inner_scalar_right";"1 2+.×3";"9")
cs5:cs5,,("key_rank3_count";"y←3 2 2⍴1 2 3 4 5 6 1 2 1 2 3 4\n{≢⍵}⌸y";"2 1")
cs5:cs5,,("stencil_rank3_shape";"x←2 2 2⍴⍳8\nf←{+/,⍵}⌺2 2 2\n⍴f x";"2 2 2")
cs5:cs5,,("stencil_rank3_val";"x←2 2 2⍴⍳8\nf←{+/,⍵}⌺2 2 2\n(f x)[0;0;0]";"28")
cs5:cs5,,("stencil_rank3_sum";"x←2 2 2⍴⍳8\nf←{+/,⍵}⌺2 2 2\ny←f x\n+/,y";"126")
/ ---- encode/decode: Dyalog APL reference cases ----
cs5:cs5,,("encode_scalar_radix";"10⊤5 15 125";"5 5 5")
cs5:cs5,,("encode_zero_lead";"0 10⊤5 15 125";"0 1 12\n5 5 5")
cs5:cs5,,("encode_float_radix";"0 1⊤1.25 10.5";"1 10\n0.25 0.5")
cs5:cs5,,("encode_zero_radix";"8 0⊤75";"0 75")
cs5:cs5,,("encode_neg_residue";"0 2 2⊤¯1";"¯1 1 1")
cs5:cs5,,("encode_residue";"4 13⊤1 13 52 53 0 51";"0 1 0 0 0 3\n1 0 0 1 0 12")
cs5:cs5,,("encode_matrix_radix_shape";"A←8 3⍴2 0 0 2 0 0 2 0 0 2 0 0 2 8 0 2 8 0 2 8 16 2 8 16\n⍴A⊤75";"8 3")
cs5:cs5,,("encode_matrix_radix_val";"A←8 3⍴2 0 0 2 0 0 2 0 0 2 0 0 2 8 0 2 8 0 2 8 16 2 8 16\n(A⊤75)[7;2]";"11")
cs5:cs5,,("decode_scalar_radix";"60⊥3 13";"193")
cs5:cs5,,("decode_poly";"2⊥1 0 1 0";"10")
cs5:cs5,,("decode_scalar_y";"2 3 4⊥1";"17")
cs5:cs5,,("decode_scalar_y_matrix";"2 3 4⊥1 2⍴5 6";"85 102")
cs5:cs5,,("decode_matrix_scalar_x";"2⊥2 2⍴1 0 1 1";"3 1")
cs5:cs5,,("decode_matrix_xy";"M←3 8⍴0 0 0 0 1 1 1 1 0 0 1 1 0 0 1 1 0 1 0 1 0 1 0 1\nA←4 3⍴1 1 1 2 2 2 3 3 3 4 4 4\n⍴A⊥M";"4 8")
cs5:cs5,,("decode_matrix_xy_val";"M←3 8⍴0 0 0 0 1 1 1 1 0 0 1 1 0 0 1 1 0 1 0 1 0 1 0 1\nA←4 3⍴1 1 1 2 2 2 3 3 3 4 4 4\nA⊥M";"0 1 1 2 1 2 2 3\n0 1 2 3 4 5 6 7\n0 1 3 4 9 10 12 13\n0 1 4 5 16 17 20 21")
cs5:cs5,,("decode_unit_axis";"M←3 8⍴0 0 0 0 1 1 1 1 0 0 1 1 0 0 1 1 0 1 0 1 0 1 0 1\nB←2 1⍴2 10\nB⊥M";"0 1 2 3 4 5 6 7\n0 1 10 11 100 101 110 111")
/ ---- review regression cases ----
cs5:cs5,,("inner_overflow_vec";"9223372036854775807 1 +.× 1 1";"DOMAIN ERROR")
cs5:cs5,,("inner_overflow_mat";"m←2 2⍴9223372036854775807 0 0 1⋄m+.×m";"DOMAIN ERROR")
cs5:cs5,,("each_dyadic_vec_matrix";"v←10 20⋄x←2 2⍴1 2 3 4⋄v +¨ x";"11 12\n23 24")
cs5:cs5,,("each_dyadic_matrix_vec";"x←2 2⍴1 2 3 4⋄v←10 20⋄x +¨ v";"11 12\n23 24")
cs5:cs5,,("intersect_atom_empty_shape";"⍴'z'∩'abc'";"0")
cs5:cs5,,("intersect_atom_empty_num_shape";"⍴2∩1 3";"0")
cs5:cs5,,("intersect_atom_hit";"2∩1 2";"2")
cs5:cs5,,("without_atom_keep";"2~1 3";"2")
cs5:cs5,,("without_atom_drop_char_shape";"⍴'a'~'abc'";"0")
cs5:cs5,,("without_atom_drop_num_shape";"⍴2~1 2 3";"0")
cs5:cs5,,("nub_empty_char_shape";"⍴≠''";"0")
cs5:cs5,,("nub_empty_char_where_shape";"⍴(⍸≠'')";"0")
cs5:cs5,,("nub_empty_num_where_shape";"⍴(⍸≠⍬)";"0")
cs5:cs5,,("rotate_scalar";"1⌽5";"5")
cs5:cs5,,("rotate_first_scalar";"1⊖5";"5")
cs5:cs5,,("at_shape_error";"({2 2⍴⍵}@0 1)⍳4";"LENGTH ERROR")
cs5:cs5,,("at_local_assign";"{f←10 20@2 4⋄f ⍳5} 0";"0 1 10 3 20")
cs5:cs5,,("ucs_empty_shape";"⍴⎕UCS ⍬";"0")
cs5:cs5,,("ucs_roundtrip";"⎕UCS 65 66";"AB")
cs5:cs5,,("ucs_back";"⎕UCS 'AB'";"65 66")
cs5:cs5,,("ucs_range_hi";"⎕UCS 300";"DOMAIN ERROR")
cs5:cs5,,("ucs_range_neg";"⎕UCS ¯1";"DOMAIN ERROR")
cs5:cs5,,("ucs_nonint";"⎕UCS 65.5";"DOMAIN ERROR")
cs5:cs5,,("binomial_large";"2!1000000000000000000";"DOMAIN ERROR")
cs5:cs5,,("binomial_vec_small";"2!5 6";"10 15")
/ ---- evaluation order (inline side effects) and nested boxed array ops ----
cs5:cs5,,("eval_order_add_rhs_assign";"m←0
m+(m←5)";"10")
cs5:cs5,,("eval_order_left_assign";"m←0
(m←2)+m
m";"2
2")
cs5:cs5,,("eval_order_ref_after_rhs";"a←1 2 3
(a←10 20 30)+a";"11 22 33")
cs5:cs5,,("eval_order_leftmost_last";"m←0
(m←5)+(m←6)
m";"11
5")
cs5:cs5,,("eval_order_mod_rhs";"x←10
x+←(x←5)
x";"10
10")
cs5:cs5,,("eval_order_index_rhs";"v←1 2 3
v[1]←⊃(v←10 20 30)
v";"10 10 30")
cs5:cs5,,("eval_order_bind_left";"m←1
f←{⍺,⍵}
(m←2)∘f m
m";"2 1
2")
cs5:cs5,,("eval_order_outer";"m←0
(m←1 2)∘.×(m←3 4)";"3 4
6 8")
cs5:cs5,,("eval_order_compress";"m←0
(m←1 0 1)⌿(m←10 20 30)
m";"10 30
1 0 1")
cs5:cs5,,("eval_order_multi_mod_inline";"d←10 20 30 40
k←1 2 3 4
c←'abcd'
m←0 0 0 0
d k c m⌿⍨←⊂1+m←1 0 1 0
d
k
c
m";"10 10 20 30 30 40
1 1 2 3 3 4
aabccd
1 1 0 1 1 0")
cs5:cs5,,("eval_order_dfn_local";"f←{m←1 ⋄ m+(m←5)}
f 0";"10")
cs5:cs5,,("nested_lam_boxes";"e←(⊂1 2)⍪(⊂3 4 5)
e";"1 2
3 4 5")
cs5:cs5,,("nested_scan_laminate";"g←(⊂1 2)(⊂3 4 5)
⍪⍀g";"1 2
1 2
3 4 5")
cs5:cs5,,("nested_scan_laminate_last";"g←(⊂1 2)(⊂3 4 5)
(⍪\\g)≡⍪⍀g";"1")
cs5:cs5,,("nested_scan_laminate_rotate";"g←(⊂1 2)(⊂3 4 5)
¯1⊖⍪⍀g";"1 2
3 4 5
1 2")
cs5:cs5,,("nested_rotate_box_first";"g←(⊂1 2)(⊂3 4 5)
1⊖g";"3 4 5
1 2")
cs5:cs5,,("nested_rotate_box_last";"g←(⊂1 2)(⊂3 4 5)
1⌽g";"3 4 5
1 2")
cs5:cs5,,("nested_dyadic_each_boxes";"g←(⊂1 2)(⊂3 4 5)
(g){⊃⍵}¨g";"1 2
3 4 5")
cs5:cs5,,("nested_scan_key_boxes";"_ M S K Q←⍳5
x←2 3
rhs←2 3 3 3 3 2 3 3 3 3 3
g←{⊂1↓⍵-≢x}⌸rhs
⍪⍀g";"3
3
0 1 2 4 5 6 7 8")
cs5:cs5,,("nested_scan_key_rotate";"_ M S K Q←⍳5
x←2 3
rhs←2 3 3 3 3 2 3 3 3 3 3
g←{⊂1↓⍵-≢x}⌸rhs
¯1⊖⍪⍀g";"3
0 1 2 4 5 6 7 8
3")
cs5:cs5,,("nested_interval_boxes";"a←(⊂1 2)(⊂3 4 5)(⊂6 7)
a⍸⊂3 4 5";"1")
cs5:cs5,,("nested_interval_boxes_vec";"a←(⊂1 2)(⊂3 4 5)(⊂6 7)
a⍸(⊂0 1)(⊂6 7)";"¯1 2")
