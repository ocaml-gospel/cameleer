open Format
open Ml_lang

open Gospel
module UPrint = Upretty_printer

(* some useful combinators *)
let pp_newline fmt () = fprintf fmt "@\n"
let pp_newline_newline fmt () = fprintf fmt "@\n@\n"
let pp_space fmt () = fprintf fmt " "
let pp_coma fmt () = fprintf fmt ", "

let protect_on b f =
  if b then "(" ^^ f ^^ ")"
  else f

let pp_constant fmt (c: constant) =
  match c with
  | CNum n -> fprintf fmt "%d" n
  | CBool b -> fprintf fmt "%b" b
  | CUnit -> fprintf fmt "()"

let pp_op fmt (op: op) =
  match op with
  | OPAdd -> fprintf fmt "+"
  | OPMinus -> fprintf fmt "-"
  | OPMult -> fprintf fmt "*"
  | OPDiv -> fprintf fmt "/"
  | OPEq -> fprintf fmt "="
  | OPLe -> fprintf fmt "<="
  | OPMod -> fprintf fmt "%%"
  | OPLt -> fprintf fmt "<"
  | OPGe -> fprintf fmt ">="
  | OPGt -> fprintf fmt ">"
  | OPAnd -> fprintf fmt "&&"
  | OPOr -> fprintf fmt "||"
  | OPNot -> fprintf fmt "not"
  | OPNe -> fprintf fmt "<>"

let pp_id fmt id =
  fprintf fmt "%s" id.id_name

let rec pp_pty fmt (ty : Parsetree.core_type) =
  let p fmt = fprintf fmt in
  let pp_sep = pp_print_space in
  match ty.ptyp_desc with
  | Parsetree.Ptyp_any -> p fmt "any"
  | Parsetree.Ptyp_var v -> p fmt "'%s" v
  | Parsetree.Ptyp_arrow (_, _, _) -> p fmt "->"
  | Parsetree.Ptyp_tuple l ->
      p fmt "ptuple(%a)" (pp_print_list pp_pty ~pp_sep) l
  | Parsetree.Ptyp_constr (n, []) ->
      let s = Expression_coma.string_of_longident n.txt in
      p fmt "%s" s
  | Parsetree.Ptyp_constr (n, pl) ->
      let s = Expression_coma.string_of_longident n.txt in
      p fmt "%s (%a)" s (pp_print_list pp_pty ~pp_sep) pl
  | Parsetree.Ptyp_object (_, _) -> p fmt "obj"
  | Parsetree.Ptyp_class (_, _) -> p fmt "class"
  | Parsetree.Ptyp_alias (_, _) -> p fmt "alias"
  | Parsetree.Ptyp_variant (_, _, _) -> p fmt "variant"
  | Parsetree.Ptyp_poly (_, _) -> p fmt "poly"
  | Parsetree.Ptyp_package _ -> p fmt "package"
  | Parsetree.Ptyp_extension _ -> p fmt "extension"

let pp_binder fmt (id, pty) =
  match pty with
  | None -> fprintf fmt "%a" pp_id id
  | Some pty ->
      fprintf fmt "(%a: %a)" pp_id id pp_pty pty

let rec pp_pattern ?(paren=false) fmt {ppat_desc; _} =
  match ppat_desc with
  | PWild ->
      fprintf fmt "_"
  | PVar x ->
      fprintf fmt "%s" x.id_name
  | PCons (id, []) ->
      fprintf fmt "%s" id.id_name
  | PCons (id, [a]) ->
      fprintf fmt "%s %a" id.id_name (pp_pattern ~paren:true) a
  | PCons (id, args) ->
      fprintf fmt (protect_on paren "%s @[(%a)@]") id.id_name
        (pp_print_list ~pp_sep:pp_coma pp_pattern) args
  | PTuple (args) ->
      fprintf fmt (protect_on paren "@[%a@]")
        (pp_print_list ~pp_sep:pp_coma pp_pattern) args
  | PCast (p, t) ->
      fprintf fmt (protect_on paren "@[%a: %a@]")
        (pp_pattern ~paren:true) p
        pp_pty t
  | PCst c ->
      fprintf fmt (protect_on paren "@[%a@]")
      pp_constant c

let rec pp_expr fmt (e: expr) =
  match e.expr_desc with
  | EFail ->
      fprintf fmt "fail"
  | EAssert (_phi, e) ->
      fprintf fmt "assert { ... };@\n%a" pp_expr e
  | EHide e ->
      fprintf fmt "hide @[%a@]" pp_expr e
  | ELet (x, a1, e2) ->
      fprintf fmt "let %a =@;<1 2>@[%a@]@ in@ @[%a@]"
        pp_binder x (fun fmt a -> pp_atom fmt a) a1 pp_expr e2
  | ELetRef (x, a1, e2) ->
      fprintf fmt "let %a = ref@;<1 2>@[%a@]@ in@ @[%a@]"
        pp_binder x (fun fmt a -> pp_atom fmt a) a1 pp_expr e2
  | EAssignRef (r, a1, e2) ->
      fprintf fmt "%s :=@;<1 2>@[%a@];@ @[%a@]"
        r.id_name (fun fmt a -> pp_atom fmt a) a1 pp_expr e2
  | EApp (c, al, cl) ->
      fprintf fmt "@[<hov 2>%a @[%a@] @[%a@]@]" pp_callable c
        (pp_print_list ~pp_sep:pp_space (pp_atom ~paren:true)) al
        (pp_print_list ~pp_sep:pp_space pp_callable) cl
  | EIf (a, e1, e2) ->
      fprintf fmt "if@ %a@ @[then@;<1 2>@[%a@]@\nelse@;<1 2>@[%a@]@]"
        (pp_atom ~paren:false) a pp_expr e1 pp_expr e2
  | EMatch (a, pel) ->
      fprintf fmt "@[match @[%a@] with@\n@[%a@]@]"
        (pp_atom ~paren:false) a
        (pp_print_list ~pp_sep:pp_newline pp_ppat_expr) pel
  | ELetK (k, xs, o, e1, e2) ->
      fprintf fmt "let %s %a %a=@;<1 2>@[%a@]@ in@ @[%a@]"
        k.id_name
        (pp_print_list ~pp_sep:pp_space pp_binder) xs
        (pp_print_list ~pp_sep:pp_newline pp_kont) o
        pp_expr e1 pp_expr e2

and pp_atom ?(paren=false) fmt (a: atom) =
  match a.atom_desc with
  | ABinop (a1, op, a2) ->
      fprintf fmt (protect_on paren "@[%a %a %a@]")
        (pp_atom ~paren) a1
        pp_op op
        (pp_atom ~paren) a2
  | AUnop (op, a1) ->
      fprintf fmt (protect_on paren "@[%a %a@]") pp_op op (pp_atom ~paren) a1
  | ACst c -> fprintf fmt "%a" pp_constant c
  | AFun (_, binder, e) ->
      let (x, _) = binder in
      fprintf fmt (protect_on true "fun %s ->@;<1 2>@[%a@]")
        x.id_name pp_expr e
  | AId x -> fprintf fmt "%s" x.id_name
  | ARef x -> fprintf fmt "&%s" x.id_name
  | ATuple al ->
      fprintf fmt "@[(%a)@]" (pp_print_list ~pp_sep:pp_coma pp_atom) al
  | ACons (c, []) -> fprintf fmt "%s" c.id_name
  | ACons (c, [a]) ->
      fprintf fmt (protect_on paren "%s %a") c.id_name
        (pp_atom ~paren) a
  | ACons (c, al) ->
      fprintf fmt (protect_on paren "%s @[(%a)@]") c.id_name
        (pp_print_list ~pp_sep:pp_coma pp_atom) al
  | ACast (a, t) ->
      fprintf fmt (protect_on paren "%a : %a") (pp_atom ~paren) a pp_pty t

and pp_ppat_expr fmt (p, e) =
  fprintf fmt "@[<hov 4>| %a ->@ @[%a@]@]"
    (pp_pattern ~paren:false) p pp_expr e

and pp_callable fmt c =
  match c.callable_desc with
  | CId id -> fprintf fmt "%a" pp_id id
  | CFun (xs, ks, e) ->
      fprintf fmt "(fun %a%s%a ->@;<1 2>@[%a@])"
        (pp_print_list pp_binder) xs
        (if xs <> [] && ks <> [] then " " else "")
        (pp_print_list pp_id) ks
        pp_expr e

and pp_kont fmt {kont_id; kont_arg; kont_kont; _} =
  let ppp fmt (a,_) = fprintf fmt "%a" pp_id a in
  fprintf fmt (protect_on true "%a@;<1 4>@[%a@]@;<1 4>@[%a@]") pp_id kont_id
    (pp_print_list ppp) kont_arg
    (pp_print_list ~pp_sep:pp_newline pp_kont) kont_kont


let pp_rec fmt = function
  | Asttypes.Recursive -> fprintf fmt " rec"
  | Nonrecursive -> ()

let pp_id fmt {id_name; _} =
  fprintf fmt "%s" id_name

let pp_decl fmt (d: declaration) =
  match d.decl_desc with
  | DFun (rec_flag, id, xs, pre, olds, ks, e) ->
      ignore pre; ignore olds; (* TODO *)
      fprintf fmt "@[let%a %s @[%a@]%s@[%a@]@ =@;<1 2>@[%a@]@]"
        pp_rec rec_flag id.id_name
        (pp_print_list ~pp_sep:pp_space pp_binder) xs
        (if xs <> [] && ks <> [] then " " else "")
        (pp_print_list ~pp_sep:pp_space pp_kont) ks
        pp_expr e
  | DType (rec_flag, td) ->
      fprintf fmt "@[%a@]"
        UPrint.s_type_declaration_rec_flag (rec_flag, td)
  | DType2 (name, model) ->
      fprintf fmt "type %s (* modeled: %s *)" name model
  | DFunction fd ->
      fprintf fmt "@[%a@]" UPrint.function_ fd
  | DProp _ ->
      fprintf fmt "@[lemma ...@]"
  | DInductive _ ->
      fprintf fmt "@[inductive ...@]"
(* FIXME: no suitable printer for axiom/lemma in [UPrint] *)

let pp_program fmt =
  pp_print_list ~pp_sep:pp_newline_newline pp_decl fmt

let print_program p =
  Format.printf "%a@." pp_program p
