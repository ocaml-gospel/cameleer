(* match on a constructor nested in another one (issue #42) *)

type key = int
type value = int
type color = Red | Black
type tree = Leaf | Node of color * tree * key * value * tree

let f (t : tree) : int =
  match (t: tree) with
  | Leaf -> 1
  | Node ((Red : color), (l: tree), (k: key), (v: value), (r: tree)) -> 2
  | Node (Black, (l: tree), (k: key), (v: value), (r: tree)) -> 3
(*@ n = f t
      ensures match t with
              | Leaf -> n = 1
              | Node Red _ _ _ _ -> n = 2
              | Node Black _ _ _ _ -> n = 3 *)
