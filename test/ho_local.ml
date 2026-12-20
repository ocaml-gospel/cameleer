(* Many tests about (local) HO definitions *)

let one (x: int) : bool =
  let (k: int -> bool) = fun (j: int) -> j = 1 in
  k x
(*@ requires true
    ensures  result <-> x = 1 *)

let equal (x: int) : bool =
  let (eq: int -> int -> bool) = fun (n: int) (m: int) -> n = m in
  eq x x
(*@ requires true
    ensures  result *)

let one_spec (x: int) : bool =
  let b (x: int) : bool = x = 1
  (*@ r = b x
        requires true
        ensures  r <-> x = 1 *)
  in
  b x
(*@ requires x > 1
    ensures  not result *)

let fun_spec (x: int) : bool = (* the same, with the spec on the [fun] *)
  let (b: int -> bool) =
    ((fun (x: int) -> x = 1)
     (*@ r = b x
           requires true
           ensures  r <-> x = 1 *))
  in
  b x
(*@ requires x > 1
    ensures  not result *)

let opaque (x: int) : bool = (* no ensures gives [ensures true] *)
  let b (x: int) : bool = x = 1
  (*@ requires true *)
  in
  let (_r: bool) = b x in
  true
(*@ requires true
    ensures  result *)

let rec loop (x: int) : bool =
  let rec b (x: int) : bool =
    let eq (n: int) (m: int) : bool = n = m in
    if x < 10 then eq x x
    else b x
  (*@ requires true *)
  in
  if x < 10 then b x
  else loop x
(*@ requires true
    ensures  true *)

let app (i: int)
  ((k : int -> bool)
    (*@ b = k j
          requires j > 0
          ensures  b -> j > 10 *))
: bool =
  if i > 0 then
    let (i: int) = i + 10 in k i
  else k 10
(*@ requires true
    ensures  result -> i > 0 *)

let use_app (x: int) : bool =
  let (gt: int -> bool) = fun (j: int) -> j > 12 in
  app x gt
(*@ requires true
    ensures  result -> x > 0 *)
