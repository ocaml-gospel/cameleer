(* match on integer constants *)
let is_zero (x: int) : bool =
  match (x: int) with
  | 0 -> true
  | _ -> false
(*@ b = is_zero x
      requires true
      ensures b <-> x = 0 *)

let rec fib (n: int) : int =
  match (n: int) with
  | 0 -> 0
  | 1 -> 1
  | _ ->
      let (a: int) = fib (n - 1) in
      let (b: int) = fib (n - 2) in
      a + b
(*@ r = fib n
      requires n >= 0
      variant  n
      ensures  0 <= r
      ensures  n >= 1 -> r >= 1 *)

type expr = Cst of int | Mul of expr * int

(*@ function eval (e: expr) : integer =
      match e with
      | Cst c -> c
      | Mul e n -> eval e * n *)

(* [times e n] is [e * n], simplified *)
let times (e: expr) (n: int) : expr =
  match ((e: expr), (n: int)) with
  | (_, 0) -> Cst 0
  | (Cst 0, _) -> Cst 0
  | (_, 1) -> e
  | (Cst c, _) -> let (v: int) = c * n in Cst v
  | (_, _) -> Mul (e, n)
(*@ r = times e n
      requires true
      ensures  eval r = eval e * n *)
