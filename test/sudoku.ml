(* run_tests: --stdlib seq.Seq,int.EuclideanDivision *)

(* Sudoku solver, after why3/examples/coma/sudoku.coma. *)

type sudoku [@@coma "seq int"]

(*@ function row (c: integer) : integer = div c 9 *)
(*@ function col (c: integer) : integer = mod c 9 *)
(*@ function grp (c: integer) : integer = 3 * (div (row c) 3) + div (col c) 3 *)

(*@ predicate same_zone (c1 c2: integer) =
      row c1 = row c2 || col c1 = col c2 || grp c1 = grp c2 *)

(*@ predicate bounds (c: integer) = 0 <= c < 81 *)
(*@ predicate filled (v: integer) = 1 <= v <= 9 *)

(*@ predicate compatible (g: sudoku) (i1 i2: integer) =
      i1 <> i2 /\ same_zone i1 i2 -> g[i1] <> g[i2] *)

(*@ predicate correct (g: sudoku) (p: integer) =
      bounds p /\ filled g[p] /\
      forall c. bounds c -> compatible g c p *)

(*@ predicate wf (g: sudoku) =
      length g = 81 /\
      (forall i. bounds i -> 0 <= g[i] <= 9) /\
      (forall i. bounds i -> filled g[i] -> correct g i) *)

(*@ predicate solution (g: sudoku) =
      forall i. bounds i -> correct g i *)

(*@ predicate filled_upto (g: sudoku) (c: integer) =
      forall i. 0 <= i < c -> filled g[i] *)

(*@ predicate extends (g1 g2: sudoku) =
      forall i. bounds i -> filled g1[i] -> g2[i] = g1[i] *)

(*@ predicate impossible (g: sudoku) =
      forall g'. extends g g' -> solution g' -> false *)

(*@ lemma propagation_wf :
      forall g. wf g ->
      forall i. bounds i ->
      forall v. filled v -> correct g[i <- v] i ->
      wf g[i <- v] *)

(*@ lemma extends_set :
      forall g g' c. length g = 81 -> bounds c -> g[c] = 0 ->
      extends g g' -> extends g[c <- g'[c]] g' *)

(*@ lemma impossible_all_values :
      forall g c. length g = 81 -> bounds c -> g[c] = 0 ->
      (forall w. filled w -> impossible g[c <- w]) ->
      impossible g *)

let get (g: sudoku) (i: int) : int = assert false
(*@ requires 0 <= i < length g
    ensures  result = g[i] *)

let set (g: sudoku) (i: int) (v: int) : sudoku = assert false
(*@ requires 0 <= i < length g
    ensures  result = g[i <- v] *)

let zone (c1: int) (c2: int) : bool = assert false
(*@ requires true
    ensures  result <-> same_zone c1 c2 *)

exception Conflict
exception Solved of sudoku

let rec for_cells (g: sudoku) (c: int) (i: int)
    ((f : int -> unit)
       [@gospel "u = f j
                 requires 0 <= j < 81
                 ensures  compatible g c j
                 raises   Conflict -> not compatible g c j"]) : unit =
  if i < 81 then begin
    f i;
    for_cells g c (i + 1) f
  end
(*@ requires 0 <= i <= 81
    variant  81 - i
    ensures  forall j. i <= j < 81 -> compatible g c j
    raises   Conflict -> exists j. bounds j /\ not compatible g c j *)

let check (g: sudoku) (c: int) : bool =
  let (f: int -> unit) = fun (j: int) ->
    if j <> c then
      let (z: bool) = zone c j in
      if z then
        let (gj: int) = get g j in
        let (gc: int) = get g c in
        if gj = gc then raise Conflict in
  try
    for_cells g c 0 f;
    true
  with Conflict -> false
(*@ requires length g = 81 /\ bounds c
    ensures  result <-> (forall j. bounds j -> compatible g c j) *)

let rec solve (g: sudoku) (c: int) : unit =
  if c = 81 then raise (Solved g)
  else
    let (gc: int) = get g c in
    if gc <> 0 then solve g (c + 1)
    else
      let rec (try_from: int -> unit) =
        (fun (v: int) ->
          if v <= 9 then begin
            let (g2: sudoku) = set g c v in
            let (ok: bool) = check g2 c in
            if ok then solve g2 (c + 1);
            try_from (v + 1)
          end)
        [@gospel "u = try_from v
                  requires 1 <= v <= 10
                  variant  10 - v
                  ensures  forall w. v <= w <= 9 -> impossible g[c <- w]
                  raises   Solved s -> extends g s /\\ solution s"]
      in
      try_from 1
(*@ requires wf g /\ 0 <= c <= 81 /\ filled_upto g c
    variant  81 - c
    ensures  impossible g
    raises   Solved s -> extends g s /\ solution s *)

let solve_main (g: sudoku) : sudoku option =
  try
    solve g 0;
    None
  with Solved (s: sudoku) -> Some s
(*@ requires wf g
    ensures  match result with
             | None -> impossible g
             | Some s -> extends g s /\ solution s *)
