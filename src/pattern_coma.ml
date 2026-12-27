open Ml_lang

module E      = Expression_coma
module PPML   = Pp_ml_lang
module PPComa = Pp_coma
module Sid = Set.Make(struct
  type t = id
  let compare a b = String.compare a.id_name b.id_name
end)

let dummy_location =
  let loc_start, loc_end = E.dummy_loc in
  let loc_ghost = false in
  Location.{ loc_start ; loc_end ; loc_ghost }

exception NonExhaustive
exception ListCons

(* type_name \leadsto (constructors, params) *)
let (htypes : (string, (string * Parsetree.core_type list) list) Hashtbl.t)
  = Hashtbl.create 16

let expand = E.expand
let haliases = E.haliases

let get_type_informations t s =
  if s = "::" then raise ListCons else
  match Hashtbl.find_opt htypes t with
  | Some cs ->
      List.assoc s cs
  | None -> []

(** get the type of an atom *)
let rec atom_types a = match a.atom_desc with
  | ACast (_,t) -> [t]
  | AId id ->
      failwith (Format.sprintf "missing type for `%s'" id.id_name)
  | ABinop (_, _, _) -> assert false
  | AUnop (_, _) -> assert false
  | ARef _ -> assert false
  | ACst _ -> assert false
  | AFun (_, _, _) -> assert false
  | ATuple a ->
      List.map (fun a ->
        match atom_types a with
        | [t] -> t
        | _ -> failwith "broken assumption: tuple of tuple are forbidden")
      a
  | ACons (_, _) -> assert false

let rec is_tuple a = match a.atom_desc with
  | ACast (a, _) -> is_tuple a
  | ATuple _ -> true
  | _ -> false

let rec get_tuple a =
  assert (is_tuple a);
  match a.atom_desc with
  | ACast (a, _) -> get_tuple a
  | ATuple at -> at
  | _ -> assert false

let rec p_is_tuple p = match p.ppat_desc with
  | PCast (p, _) -> p_is_tuple p
  | PTuple _ -> true
  | _ -> false

let rec p_get_tuple p =
  assert (p_is_tuple p);
  match p.ppat_desc with
  | PCast (p, _) -> p_get_tuple p
  | PTuple at -> at
  | _ -> assert false

let rec is_simple p = match p.ppat_desc with
  | PWild | PVar _ -> true
  | PCast (p, _) -> is_simple p
  | _ -> false

let rec p_cst p = match p.ppat_desc with
  | PCst c -> Some c
  | PCast (p, _) -> p_cst p
  | _ -> None

let rec get_constr p = match p.ppat_desc with
  | PCst _ | PWild | PVar _ | PTuple _ ->
      raise (Invalid_argument "get_constr")
  | PCons (c, _) -> c
  | PCast (p, _) -> get_constr p

let rec get_pargs p = match p.ppat_desc with
  | PCons (_, pl) -> pl
  | PCast (p, _) -> get_pargs p
  | _ -> raise (Invalid_argument "get_pargs")

let rec change_pargs p na = match p.ppat_desc with
  | PCons (c, _) -> { p with ppat_desc = PCons (c, na) }
  | PCast (p, t) -> { p with ppat_desc = PCast (change_pargs p na, t) }
  | _ -> raise (Invalid_argument "change_pargs")

let pattern_type p = match p.ppat_desc with
  | PCast (_, t) -> t
  | _ -> raise (Invalid_argument "pattern_type")

let core_type_to_string t =
  match Parsetree.(t.ptyp_desc) with
  | Parsetree.Ptyp_constr ({ txt; loc = _ }, _) -> E.string_of_longident txt
  | Parsetree.Ptyp_tuple _ -> "*"
  | Parsetree.Ptyp_var s -> s
  | Parsetree.Ptyp_any -> assert false
  | Parsetree.Ptyp_arrow (_, _, _) -> assert false
  | Parsetree.Ptyp_object (_, _) -> assert false
  | Parsetree.Ptyp_class (_, _) -> assert false
  | Parsetree.Ptyp_alias (_, _) -> assert false
  | Parsetree.Ptyp_variant (_, _, _) -> assert false
  | Parsetree.Ptyp_poly (_, _) -> assert false
  | Parsetree.Ptyp_package _ -> assert false
  | Parsetree.Ptyp_extension _ -> assert false

type tov = Concrete of string | Abstract of string
let _pp_tov fmt =
  let open Format in
  function Concrete s -> fprintf fmt "%s" s
         | Abstract s -> fprintf fmt "'%s" s

let rec get_vars_core_type t =
  match t.Parsetree.ptyp_desc with
  | Parsetree.Ptyp_constr ({ txt; _}, []) -> [ Concrete (E.string_of_longident txt) ]
  | Parsetree.Ptyp_constr (_, l) -> List.concat_map get_vars_core_type l
  | Parsetree.Ptyp_var s -> [ Abstract s ]
  | Parsetree.Ptyp_tuple _ -> assert false
  | Parsetree.Ptyp_any -> assert false
  | Parsetree.Ptyp_arrow (_, _, _) -> assert false
  | Parsetree.Ptyp_object (_, _) -> assert false
  | Parsetree.Ptyp_class (_, _) -> assert false
  | Parsetree.Ptyp_alias (_, _) -> assert false
  | Parsetree.Ptyp_variant (_, _, _) -> assert false
  | Parsetree.Ptyp_poly (_, _) -> assert false
  | Parsetree.Ptyp_package _ -> assert false
  | Parsetree.Ptyp_extension _ -> assert false

let instanciate sl t =
  let rec loop t =
    match t.Parsetree.ptyp_desc with
    | Parsetree.Ptyp_constr (c, l) ->
        let l = List.map loop l in
        let ptyp_desc = Parsetree.Ptyp_constr (c, l) in
        { t with ptyp_desc }
    | Parsetree.Ptyp_var _a ->
        (try List.hd sl with _ -> failwith "broken assumption 1 type argument maximum")
        (* generalize line -1 with: List.assoc a sl *)
    | Parsetree.Ptyp_tuple l ->
        { t with ptyp_desc = Parsetree.Ptyp_tuple (List.map loop l) }
    | Parsetree.Ptyp_any -> assert false
    | Parsetree.Ptyp_arrow (_, _, _) -> assert false
    | Parsetree.Ptyp_object (_, _) -> assert false
    | Parsetree.Ptyp_class (_, _) -> assert false
    | Parsetree.Ptyp_alias (_, _) -> assert false
    | Parsetree.Ptyp_variant (_, _, _) -> assert false
    | Parsetree.Ptyp_poly (_, _) -> assert false
    | Parsetree.Ptyp_package _ -> assert false
    | Parsetree.Ptyp_extension _ -> assert false in
  loop t

let tuple_types t = match (expand t).ptyp_desc with
  | Ptyp_tuple ts -> Some ts
  | _ -> None

let list_elt t = match (expand t).ptyp_desc with
  | Ptyp_constr ({ txt = Longident.Lident "list"; _ }, [e]) -> Some e
  | _ -> None

let column_is_tuple t rl =
  match atom_types t with
  | [ty] ->
      (tuple_types ty <> None)
      && List.exists (function (p :: _, _) -> p_is_tuple p | _ -> false) rl
  | _ -> false

let compile
  ~(mk_case: atom -> (pattern * 'a) list -> 'a)
  ~(mk_let:  id -> Parsetree.core_type -> atom -> 'a -> 'a)
  ~(mk_if:   atom -> constant -> 'a -> 'a -> 'a)
  (a: atom) (rl: (pattern list * 'a) list) : 'a =
  let rec compile tl rl = match tl,rl with
    | _, [] -> (* no actions *)
        raise NonExhaustive
    | [], (_,a) :: _ -> (* no terms, at least one action *)
        a
    | _, (pl, a) :: _ :: _ when List.for_all is_simple pl ->
        (* see [Maranget 2008]: when first row is irrefutable, others are unreachable *)
        compile tl [pl, a]
    | t :: tl, _ when is_tuple t ->
        let at = get_tuple t in
        let tl = at @ tl in
        let rl = List.map (function
          | p :: tl, a when p_is_tuple p -> (p_get_tuple p @ tl), a
          | p :: pl, a ->
              let rec loop p =
                match p.ppat_desc with
                | PWild ->
                    let r = ref 0 in
                    let () = try List.iter2 (fun _ _ -> incr r) tl pl
                             with Invalid_argument _ -> () in
                    let loc = p.ppat_loc in
                    let ws = List.init !r (fun _ ->
                      E.(mk_pattern ~loc @@ PWild)) in
                    ws @ pl, a
                | PCast (p,_) -> loop p
                | PVar _ | PCst _ | PCons (_, _) | PTuple _ -> assert false in
              loop p
          | _, _ -> assert false) rl in
        compile tl rl
    | t :: tl, _ when column_is_tuple t rl ->
        (* a variable of tuple type matched against tuple patterns:
           bind its components with a single [tuple] case *)
        let[@warning "-8"] [ty] = atom_types t in
        let[@warning "-8"] (Some ts) = tuple_types ty in
        let ids = List.map (fun ty ->
          E.gen_id ~prefix:(E.mk_prefix (Some ty)) ()) ts in
        let atoms = List.map2 (fun i ty ->
          E.mk_atom (ACast (E.mk_atom (AId i), ty))) ids ts in
        let pvars = List.map2 (fun i ty ->
          E.mk_pattern (PCast (E.mk_pattern (PVar i), ty))) ids ts in
        let wilds loc = List.map (fun ty ->
          E.mk_pattern ~loc (PCast (E.mk_pattern ~loc PWild, ty))) ts in
        let rl = List.map (function
          | [], _ -> assert false
          | p :: pl, a ->
              let rec loop ty p = match p.ppat_desc with
                | PCast (p, ty) -> loop ty p
                | PTuple ps -> ps @ pl, a
                | PWild -> wilds p.ppat_loc @ pl, a
                | PVar id -> wilds p.ppat_loc @ pl, mk_let id ty t a
                | PCst _ | PCons _ -> assert false in
              loop ty p) rl in
        let ptuple = E.mk_pattern (PCast (E.mk_pattern (PTuple pvars), ty)) in
        mk_case t [ptuple, compile (atoms @ tl) rl]
    | t :: tl, _ -> (* process the leftmost column *)
        let[@warning "-8"] [ty] = atom_types t in
        let name_ty = core_type_to_string (expand ty) in
        let rl_tail, fc = (* [fc] = first column of the matrix *)
          List.fold_right (fun (pl,a) (rl, fc) ->
            match pl with [] -> assert false
            | p :: pls -> (pls, a) :: rl, p :: fc)
          rl ([],[]) in
        if List.for_all is_simple fc then begin
          let rl_tail = List.map2 (fun (pl, a) p ->
            let rec loop _ty p =
              match p.ppat_desc with
              | PWild -> a
              | PVar id ->
                  (* let[@warning "-8"] [ty] = atom_types t in *) (* TODO *)
                  mk_let id ty t a
              | PCast (p, t) -> loop t p
              | _ -> assert false in
            pl, loop ty p) rl_tail fc in
          compile tl rl_tail
        end else if List.exists (fun p -> p_cst p <> None) fc then
          (* constants: a chain of equality tests, then the default rows *)
          let rows keep = List.fold_right2 (fun p (pl, a) acc ->
            let rec take ty p = match p.ppat_desc with
              | PWild -> (pl, a) :: acc
              | PVar id -> (pl, mk_let id ty t a) :: acc
              | PCst c -> if keep c then (pl, a) :: acc else acc
              | PCast (p, ty) -> take ty p
              | PCons _ | PTuple _ -> failwith "unreachable" in
            take ty p) fc rl_tail [] in
          let csts = List.fold_left (fun acc p -> match p_cst p with
            | Some c when not (List.mem c acc) -> acc @ [c]
            | _ -> acc) [] fc in
          List.fold_right (fun c e ->
            mk_if t c (compile tl (rows (fun c' -> c' = c))) e)
            csts (compile tl (rows (fun _ -> false)))
        else
          (* the constructors present on the first column *)
          let (_, col_cons) = List.fold_right (fun p (s,acc) ->
            try let c = get_constr p in
                if Sid.mem c s then s, acc
                else Sid.add c s, ((p,c) :: acc)
            with Invalid_argument _ -> (s, acc)) fc (Sid.empty,[]) in
          let mat_c (c: id) at types = (* matrix for constructor [c] *)
            let nwilds = List.map (E.mk_wild_typed ~loc:c.id_loc) types in
            let filtered =
              (* filtered [fc] for [c], filtered [rl] for [c] *)
              List.fold_right2 (fun p (pl,a) acc ->
                let rec take ty p =
                  match p.ppat_desc with
                  | PWild -> (nwilds @ pl, a) :: acc
                  | PVar id ->
                      let a = mk_let id ty t a in
                      (nwilds @ pl, a) :: acc
                  | PCons (cc, l2) when c.id_name = cc.id_name -> (l2 @ pl, a) :: acc
                  | PCons _ -> acc
                  | PCst _ | PTuple _ -> failwith "unreachable"
                  | PCast (p, t) -> take t p in
                take ty p)
              fc rl_tail [] in
            compile (at @ tl) filtered in
          let default_mat =
            let rec collect_lets_opt ty a p =
              match p.ppat_desc with
              | PWild        -> Some a
              | PVar id      ->
                  Some (mk_let id ty t a)
              | PCast (p, t) -> collect_lets_opt t a p
              | _            -> None in
            let rl_tail = List.fold_right2 (fun (pl, a) p acc ->
              match collect_lets_opt ty a p with
              | None -> acc
              | Some a -> (pl, a) :: acc) rl_tail fc [] in
            let complete = (* avoid dead code production *)
              let present c = List.exists (fun (_, cc) -> cc.id_name = c) col_cons in
              match Hashtbl.find_opt htypes name_ty with
              | Some cs -> List.for_all (fun (c, _) -> present c) cs
              | None when name_ty = "bool" -> present "true" && present "false"
              | None -> present "[]" && present "::" in
            if rl_tail = [] || complete then []
            else [E.mk_tpattern PWild ty, compile tl rl_tail] in
          let pl = List.fold_right (fun (p,cons) acc ->
            let pargs = get_pargs p in let ts =
              try get_type_informations name_ty cons.id_name
              with ListCons -> List.map pattern_type pargs
            in
            let (t_args, p_args) = List.fold_right2 (fun arg tsi (acct, accp) ->
              let ty = try pattern_type arg with Invalid_argument _ -> tsi in
              let prefix = Expression_coma.mk_prefix (Some ty) in
              let i = E.gen_id ~prefix () in
              let a = E.mk_atom (ACast (E.mk_atom (AId i), ty)) in
              let p = E.mk_pattern (PVar i) in
              let p = E.mk_pattern (PCast (p, ty)) in
              a :: acct, p :: accp) pargs ts ([],[]) in
            let c = change_pargs p p_args in
            let mc = c, mat_c cons t_args ts in
            mc :: acc) col_cons default_mat in
          mk_case t pl in
  compile [a] rl

(* type annotate all subpatterns in [pl] *)
let annot a pl =
  let rec f ty p =
    match p.ppat_desc with
    | PCast (p', t) ->
        let ppat_desc = PCast (f ty p', t) in
        { p with ppat_desc }
    | PTuple ps ->
        let ps = match tuple_types ty with
          | Some ts when List.length ts = List.length ps -> List.map2 f ts ps
          | _ -> ps in
        let ppat_desc = PCast ({ p with ppat_desc = PTuple ps }, ty) in
        { p with ppat_desc }
    | PWild | PVar _ | PCst _ ->
        let ppat_desc = PCast (p, ty) in
        { p with ppat_desc }
    | PCons (c, pl2) when c.id_name = "::" || c.id_name = "[]" ->
        let tys = match pl2, list_elt ty with
          | [], _ -> []
          | _, Some e -> [e; ty]
          | _, None -> List.map pattern_type pl2 in
        let pl2 = List.map2 f tys pl2 in
        let pc = E.mk_pattern (PCons (c, pl2)) in
        { p with ppat_desc = PCast (pc, ty) }
    | PCons (c, pl2) ->
        let name_ty = core_type_to_string (expand ty) in
        let tys =
          try get_type_informations name_ty c.id_name
          with ListCons -> List.map pattern_type pl2 in
        let sl = get_vars_core_type (expand ty) in
        let tys' = (* instanciate sl in tys *)
          (* let sl = assert false in (* faire la liste d'assoc *) *)
          let mk_core_type ptyp_desc =
            let ptyp_loc = dummy_location in
            Parsetree.
            { ptyp_desc; ptyp_loc; ptyp_loc_stack=[]; ptyp_attributes=[] } in
          let sl = List.map (fun s ->
            let loc = dummy_location in
            let txt = Longident.Lident (match s with
              | Abstract s -> "'" ^ s
              | Concrete s -> s) in
            mk_core_type @@ Parsetree.Ptyp_constr ({loc;txt}, [])
            ) sl in
          List.map (instanciate sl) tys in
        let pl2 = List.map2 f tys' pl2 in
        let pc = E.mk_pattern (PCons (c, pl2)) in
        let ppat_desc = PCast (pc, ty) in
        { p with ppat_desc } in
  let rec split_ptuple p ts =
    match p.ppat_desc with
    | PCast (p', t) ->
        List.map (fun p -> { p with ppat_desc = PCast (p, t) })
                 (split_ptuple p' ts)
    | PTuple l -> l
    | PWild        -> List.map E.mk_wild_typed ts
    | PVar _       -> assert false
    | PCons (_, _) -> assert false
    | PCst _       -> assert false in
  match atom_types a with
  | [    ] -> assert false (* unreachable *)
  | [ ty ] -> List.map (fun (p,action) -> f ty p, action) pl
  | ts ->
      List.map (fun (p,a) ->
        let sp = split_ptuple p ts in
        let sp = List.map2 f ts sp in
        let pt = { p with ppat_desc = PTuple sp } in
        pt, a) pl

let rec expr e = match e.expr_desc with
  | EFail -> e
  | EAssert (phi,e) ->
      let expr_desc = EAssert (phi, expr e) in
      { e with expr_desc }
  | EHide e ->
      let expr_desc = EHide (expr e) in
      { e with expr_desc }
  | ELet (k, a, e2) ->
      let expr_desc = ELet (k, atom a, expr e2) in
      { e with expr_desc }
  | ELetRef (k, a, e2) ->
      let expr_desc = ELetRef (k, atom a, expr e2) in
      { e with expr_desc }
  | EAssignRef (r, a, e2) ->
      let expr_desc = EAssignRef (r, atom a, expr e2) in
      { e with expr_desc }
  | ELetK (k, id, o, e1, e2) ->
      let expr_desc = ELetK (k, id, o, expr e1, expr e2) in
      { e with expr_desc }
  | EApp (c, al, cl) ->
      let c = callable c in
      let cl = List.map callable cl in
      let al = List.map atom al in
      let expr_desc = EApp (c, al, cl) in
      { e with expr_desc }
  | EIf (a, e1, e2) ->
      let a = atom a in
      let e1 = expr e1 in
      let e2 = expr e2 in
      let expr_desc = EIf (a, e1, e2) in
      { e with expr_desc }
  | EMatch (a, pl) ->
      let mk_case a pl = E.mk_expr @@ EMatch (a, pl) in
      let mk_let x bt e1 e2 =
        let b = x, Some bt in
        (* removes unnecessary cast *)
        let e1 = match e1.atom_desc with | ACast (e1, _) -> e1 | _ -> e1 in
        E.mk_expr (ELet (b, e1, e2)) in
      let pl = annot a pl in
      let pl = List.map (fun (p,e) -> [p], expr e) pl in
      let mk_if a c e1 e2 =
        let a = match a.atom_desc with | ACast (a, _) -> a | _ -> a in
        let test = E.mk_atom (ABinop (a, OPEq, E.mk_atom (ACst c))) in
        E.mk_expr (EIf (test, e1, e2)) in
      compile ~mk_case ~mk_let ~mk_if a pl

and atom a = match a.atom_desc with
  | ACst _ | AId _ | ARef _ -> a
  | ABinop (a1, o, a2) ->
      let atom_desc = ABinop (atom a1, o, atom a2) in
      { a with atom_desc }
  | AUnop (o, a) ->
      let atom_desc = AUnop (o, atom a) in
      { a with atom_desc }
  | AFun (r, b, e) ->
      let atom_desc = AFun (r, b, expr e) in
      { a with atom_desc }
  | ATuple al ->
      let al = List.map atom al in
      let atom_desc = ATuple al in
      { a with atom_desc }
  | ACons (id, al) ->
      let al = List.map atom al in
      let atom_desc = ACons (id, al) in
      { a with atom_desc }
  | ACast (a, t) ->
      let atom_desc = ACast (atom a, t) in
      { a with atom_desc }

and callable c = match c.callable_desc with
  | CId _ -> c
  | CFun (x, k, e) ->
      let e = expr e in
      let callable_desc = CFun (x, k, e) in
      { c with callable_desc }

let add_type tname (c: Parsetree.type_kind) =
  match c with
  | Ptype_open -> failwith "not implemented 0"
  | Ptype_record _ -> failwith "not implemented 1"
  | Ptype_abstract -> ()
  | Ptype_variant cl ->
      let cs = List.map (fun Parsetree.{pcd_name={txt;_}; pcd_args; _} ->
        let n = match pcd_args with
          | Pcstr_tuple l -> l
          | _ -> failwith "not implemented 3" in
        txt, n) cl in
      Hashtbl.add htypes tname cs;
      Hashtbl.replace E.variant_constructors tname (List.map fst cs)

let compile_pattern (d: declaration) =
  match d.decl_desc with
  | DFun (r,id,bl,pre,olds,kl,e) ->
      let decl_desc = DFun (r,id,bl,pre,olds,kl, expr e) in
      { d with decl_desc }
  | DType (_, dl) ->
      List.iter (fun Gospel.Uast.{ tname; tkind; tmanifest; tparams; _ } ->
        add_type tname.txt tkind;
        match tkind, tmanifest, tparams with
        | Ptype_abstract, Some t, [] -> Hashtbl.replace haliases tname.txt t
        | _ -> ()) dl;
      d
  | DFunction _
  | DType2 _
  | DInductive _
  | DProp _ -> d
