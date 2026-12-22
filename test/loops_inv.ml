(* Loop invariants (for and while loops). *)

let count (n: int) : int =
  let (res: int ref) = ref 0 in
  for i = 0 to n - 1 do
    (*@ invariant !res = i *)
    res := !res + 1
  done;
  !res
(*@ r = count n
      requires n >= 0
      ensures  r = n *)

let count_down (n: int) : int =
  let (res: int ref) = ref 0 in
  for i = n downto 1 do
    (*@ invariant !res = n - i *)
    res := !res + 1
  done;
  !res
(*@ r = count_down n
      requires n >= 0
      ensures  r = n *)

let count_while (n: int) : int =
  let (res: int ref) = ref 0 in
  let (i: int ref) = ref 0 in
  while !i < n do
    (*@ invariant 0 <= !i <= n
        invariant !res = !i *)
    res := !res + 1;
    i := !i + 1
  done;
  !res
(*@ r = count_while n
      requires n >= 0
      ensures  r = n *)

(*@ function fib (n: integer) : integer *)
(*@ axiom fib0: fib 0 = 0 *)
(*@ axiom fib1: fib 1 = 1 *)
(*@ axiom fibn: forall n. n >= 2 -> fib n = fib (n - 1) + fib (n - 2) *)

let fibonacci (n: int) : int =
  let (y: int ref) = ref 0 in
  let (x: int ref) = ref 1 in
  for i = 0 to n - 1 do
    (*@ invariant !y = fib i
        invariant !x = fib (i + 1) *)
    let (aux: int) = !y in
    y := !x;
    x := !x + aux
  done;
  !y
(*@ r = fibonacci n
      requires n >= 0
      ensures  r = fib n *)

let sum_n (n: int) : int =
  let (res: int ref) = ref 0 in
  for i = 0 to n - 1 do
    (*@ invariant 2 * !res = i * (i - 1) *)
    res := !res + i
  done;
  !res
(*@ r = sum_n n
      requires n >= 0
      ensures  2 * r = n * (n - 1) *)
