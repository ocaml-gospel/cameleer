(* let ... and ... *)
let f (a: int) : int =
  let (x: int) = a + 1 and (y: int) = a + 2 in
  x + y
(*@ r = f a
      requires true
      ensures r = 2 * a + 3 *)

let g (a: int) : int =
  let (r: int ref) = ref a
  and h (x: int) : int = x + 1
  and (z: int) = a in
  let (v: int) = h z in
  r := v;
  !r + z
(*@ r = g a
      requires true
      ensures r = 2 * a + 1 *)

(* a local function whose specification renames its parameter *)
let h (a: int) : int =
  let g (x: int) : int = x + 1
  (*@ r = g y
        requires y >= 0
        ensures r = y + 1 *) in
  g a
(*@ r = h a
      requires a >= 0
      ensures r = a + 1 *)
