(* match on a pair of constructors (issue #41) *)

type color = Red | Black

type pair = color * color

let f (c : color) : int =
  let (c2: pair) = c, c in
  match (c2 : pair) with
  | (Red, Black) -> 1
  | (Black, Red) -> 2
  | ((_: color), (_: color)) -> 3
(*@ r = f c
      ensures r = 3 *)

let g (c : color) (d : color) : int =
  let (c2: pair) = c, d in
  match (c2 : pair) with
  | (Red, Black) -> 1
  | (Black, Red) -> 2
  | ((_: color), (_: color)) -> 3
(*@ r = g c d
      ensures c = d <-> r = 3 *)
