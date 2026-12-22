exception Neg

let add (x: int) (y: int) : int = x + y
(*@ r = add a b
      ensures r = a + b *)

let pred (x: int) : int =
  if x <= 0 then raise Neg else x - 1
(*@ r = pred n
      ensures r = n - 1
      raises Neg -> n <= 0 *)

(* checks raises, ensures, requires *)
let main (x: int) : int =
  let (y: int) = add x 2 in
  pred y
(*@ r = main n
      requires n >= 0
      ensures r = n + 1
      raises Neg -> false *)

(* madness is tolerated *)
let sub (x: int) (y: int) : int = x - y
(*@ r = sub y x
      requires true
      ensures let d = y - x in r = d *)
