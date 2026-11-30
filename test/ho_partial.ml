let add (x: int) (y: int) : int = x + y
(*@ r = add x y
    requires true
    ensures r = x + y *)

let test (x: int) : int =
  let (g: int -> int) = add 1 in
  g x
(*@ requires true
    ensures result = x + 1 *)

let apply
 ((f : int -> int) [@gospel "r = f x
                             ensures r = x + 1"])
  (x: int) : int
= f x
(*@ requires true
    ensures result = x + 1 *)

let test2 (x: int) : int =
  let (g: int -> int) = add 1 in
  apply g x
(*@ requires true
    ensures result = x + 1 *)
