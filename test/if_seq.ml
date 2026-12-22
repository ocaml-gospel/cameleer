let incr_if (b: bool) (x: int) : int =
  let (r: int ref) = ref x in
  if b then r := !r + 1;
  !r
(*@ requires true
    ensures  b -> result = x + 1 *)
