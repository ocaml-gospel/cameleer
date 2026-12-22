type tree = Empty | Node of tree * int * tree

(*@ function max (x: integer) (y: integer) : integer =
      if x >= y then x
      else y *)

(*@ function height (t: tree) : integer = match t with
      | Empty -> 0
      | Node l _ r -> 1 + max (height l) (height r) *)

let max (x: int) (y: int) : int =
  if x >= y then x
  else y
(*@ r = max x y
      requires true
      ensures r = max x y *)

(* @ Comment test *)
let rec height (t: tree) : int =
  match (t: tree) with
  | Empty -> 0
  | Node (l, _, r) ->
      let (o1: int) = height l in
      let (o2: int) = height r in
      let (m: int) = max o1 o2 in
      1 + m
(* @ r = height t
      requires true
      variant t*)
      

let rec height2 (t: tree) : int =
  match (t: tree) with
  | Empty -> 0
  | Node ((l: tree), (_: int), (r: tree)) ->
      let (o1: int) = height2 l in
      let (o2: int) = height2 r in
      let (m: int) = max o1 o2 in
      1 + m
(* @ r = height t
      requires t <> Empty
      variant t
      ensures r > 0*)

let test : int =
  let (t2: tree) = Node (Empty, 1, Empty) in
  height t2



      
