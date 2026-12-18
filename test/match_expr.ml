(* match on a non-atomic expression *)

type t = A | B of int

let f (x: int) : t = if x > 0 then B x else A
(*@ r = f x
      requires true
      ensures  match r with A -> x <= 0 | B n -> n = x && x > 0 *)

let g (x: int) : int =
  match (f x : t) with
  | A -> 0
  | B n -> n
(*@ r = g x
      requires true
      ensures  r >= 0 *)

let h (x: int) : int =
  let (y: int) =
    match (f x : t) with
    | A -> 0
    | B n -> n in
  y + 1
(*@ r = h x
      requires true
      ensures  r >= 1 *)
