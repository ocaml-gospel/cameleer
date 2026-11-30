open Ppxlib
open Gospel
open Ml_lang

type raise_set

val dummy_loc : position * position
val location : Location.t -> position * position

val mk_id : ?loc:Ml_lang.location -> label -> id

val preid : Identifier.Preid.t -> id
val gen_id : ?prefix:label -> ?loc:Ml_lang.location -> unit -> id
val gen_symbol : label -> label
val mk_prefix : core_type option -> label

val cst_true  : constant
val cst_false : constant
val cst_num   : int -> constant

val atom_true  : atom_desc
val atom_false : atom_desc
val atom_num   : int -> atom_desc

val string_of_longident : Longident.t -> string

val mayraise : Uast.s_expression -> raise_set
val mk_raise_name : string -> string

val mk_atom       : ?loc:location -> atom_desc -> atom
val mk_expr       : ?loc:location -> expr_desc -> expr
val mk_pattern    : ?loc:location -> pattern_desc -> pattern
val mk_tpattern   : ?loc:location -> pattern_desc -> core_type -> pattern
val mk_wild_typed : ?loc:location -> core_type -> pattern
val mk_decl :
  rec_flag * id * binder list * Uast.term list * (binder * atom) list * kont list * expr -> declaration

val exn_type_hmap : (string, core_type option) Hashtbl.t

val debug : bool ref

val variant_constructors : (string, string list) Hashtbl.t

val haliases : (string, Parsetree.core_type) Hashtbl.t

val expand : Parsetree.core_type -> Parsetree.core_type

val constructors_of_type_name : string -> string list option

val s_value_binding : rec_flag -> Uast.s_value_binding -> id -> declaration
