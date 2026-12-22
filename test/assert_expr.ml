(* assert on an expression that is not atomic *)
let pos (x: int) : bool = x > 0
(*@ b = pos x
      requires true
      ensures b <-> x > 0 *)

let f (x: int) : int =
  assert (pos x);
  assert (x - 1 >= 0 && not (x = -1));
  assert (let (y: int) = x + 1 in y > 0);
  x - 1
(*@ r = f x
      requires x > 0
      ensures r >= 0 *)
