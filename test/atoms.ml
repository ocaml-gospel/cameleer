(* tests for nested atoms printing (parenthesis) *)

let ops (x: int) (y: int) : int =
  let (a: int) = x * (y + 1) in
  let (b: int) = x - (y - 1) in
  let (c: int) = (x + y) mod 2 in
  a + b + c
(*@ requires true
    ensures result = x * (y + 1) + (x - (y - 1)) + mod (x + y) 2 *)

let cons (x: int) : int option list =
  let (l: int option list) = [] in
  Some (x + 1) :: l
(*@ requires true
    ensures result = Some (x + 1) :: [] *)

let neg (x: int) : int =
  let (a: int) = x * (-1) in
  a - (-2)
(*@ requires true
    ensures result = 2 - x *)
