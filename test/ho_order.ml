let succ (x: int) : int = x + 1
(*@ r = succ x
    requires true
    ensures r = x + 1 *)

let app2 (x: int) ((f : int -> int) [@gospel "r = f x ensures r > x"]) : int =
  let (y: int) = f x in f y
(*@ requires true
    ensures result > x *)

let test (x: int) : int = app2 x succ
(*@ requires true
    ensures result > x *)

let test2 (x: int) : int =
  let (g: int -> int) = fun (z: int) -> z + 2 in
  app2 x g
(*@ requires true
    ensures result > x *)
