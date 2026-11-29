let k (x: int) ((y: int) [@ghost]) : int = x
(*@ requires y = x
    ensures result = y *)
let l (x: int) ((g: int) [@ghost]) : int =
  let[@ghost] (g2: int) = g + 1 in
  let (z: int) = x + 1 in
  k z g2
(*@ requires g = x
    ensures result = g + 1 *)
