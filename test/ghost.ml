
(* uncomment gives an error bc there is a non-ghost use of [g]
      let error ((g: int) [@ghost]) : int = g
*)

let f1 (x: int) ((y: int) [@ghost]) : int = x
(*@ requires x = y
    ensures  result = y *)

let f2 (a: int) ((g: int) [@ghost]) : int =
  let[@ghost] (g2: int) = g + 1 in
  let (z: int) = a + 1 in
  f1 z g2
(*@ requires g = a
    ensures  result = g + 1 *)
