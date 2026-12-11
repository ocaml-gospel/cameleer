(* test exceptions raised in closures *)

exception E

let protect
    ((f : int -> int) [@gospel "r = f y ensures r >= 0 raises E -> true"])
    (x: int) : int =
  try f x with E -> 0
(*@ requires true
    ensures  result >= 0 *)

let caller (x: int) : int =
  try
    let (g: int -> int) = fun (y: int) -> raise E in
    protect g x
  with E -> 42
(*@ requires true
    ensures  result >= 0 *)

let direct (x: int) : int =
  let (g: int -> int) = fun (y: int) -> if y < 0 then raise E else y in
  g x
(*@ requires true
    ensures  result >= 0
    raises   E -> x < 0 *)

let local_ho (x: int) : int =
  let (app: (int -> int) -> int -> int) =
    fun ((h: int -> int) [@gospel "r = h y ensures r >= 0 raises E -> y < 0"])
        (z: int) -> h z in
  let (g: int -> int) = fun (y: int) -> if y < 0 then raise E else y in
  app g x
(*@ requires true
    ensures  result >= 0
    raises   E -> x < 0 *)

let f (x: int) : int = x + 1
(*@ requires true
    ensures  result = x + 1 *)

let app ((f: int -> int) [@gospel "r = f y ensures true raises E -> true"])
    (x: int) : int = f x
(*@ requires true
    ensures  true
    raises   E -> true *)

let test (x: int) : int = f x
(*@ requires true
    ensures  result = x + 1 *)
