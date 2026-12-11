(* run_tests: --stdlib seq.Seq,seq.FreeMonoid *)

type char

type word [@@coma "seq char"]

let nth (s: word) (idx: int): char = assert false
(*@ requires 0 <= idx < length s
    ensures  result = s[idx] *)

let len (s: word): int = assert false
(*@ requires true
    ensures  result = length s *)

type re =
  | Empty
  | Epsilon
  | Char   of char
  | Alt    of re * re
  | Concat of re * re
  | Star   of re

(*@ predicate mem (w: char seq) (r: re) *)

(*@ axiom mem_eps:
      mem empty Epsilon *)
(*@ axiom mem_char:
      forall c: char. mem (singleton c) (Char c) *)
(*@ axiom mem_altl:
      forall w: char seq, r1 r2: re.
      mem w r1 -> mem w (Alt r1 r2) *)
(*@ axiom mem_altr:
      forall w: char seq, r1 r2: re.
      mem w r2 -> mem w (Alt r1 r2) *)
(*@ axiom mem_concat:
      forall w1 w2: char seq, r1 r2: re.
      mem w1 r1 -> mem w2 r2 -> mem (w1 ++ w2) (Concat r1 r2) *)
(*@ axiom mems1:
      forall r: re.
      mem empty (Star r) *)
(*@ axiom mems2:
      forall w1 w2: char seq, r: re.
      mem w1 r -> w1 <> empty -> mem w2 (Star r) -> mem (w1 ++ w2) (Star r) *)

(*@ axiom mem_inversion :
    forall z:char seq. forall z1:re.
     mem z z1 ->
     (z = (empty: char seq) /\ z1 = Epsilon) \/
     (exists c:char. z = singleton c /\ z1 = Char c) \/
     (exists r1:re, r2:re. mem z r1 /\ z1 = Alt r1 r2) \/
     (exists r1:re, r2:re. mem z r2 /\ z1 = Alt r1 r2) \/
     (exists w1:char seq, w2:char seq, r1:re, r2:re.
         mem w1 r1 /\ mem w2 r2 /\ z = (w1 ++ w2) /\ z1 = Concat r1 r2) \/
     (exists r1:re. z = (empty: char seq) /\ z1 = Star r1) \/
     (exists w1:char seq, w2:char seq, r1:re.
       mem w1 r1 /\ w1 <> empty /\ mem w2 (Star r1) /\ z = (w1 ++ w2) /\ z1 = Star r1) *)

(*@ lemma app_prefix:
  forall w1 w2: char seq.
    let k: int = length w1 in
    (w1 ++ w2)[..k] = w1 *)

(*@ lemma app_suffix:
  forall w1 w2: char seq.
    let k: int = length w1 in
    (w1 ++ w2)[k..] = w2 *)

(*@ lemma sub_app:
  forall w: char seq. forall i j k: int.
    0 <= i <= k <= j <= length w ->
      w[i..k] ++ w[k..j] = w[i..j] *)

(*@ lemma mem_star_nonempty:
  forall w: char seq. forall r: re.
    mem w (Star r) ->
    w <> empty ->
      exists k: int.
        0 < k <= length w /\
        mem w[..k] r /\
        mem w[k..] (Star r) *)

(*@ lemma split_concat:
  forall w: char seq. forall r1 r2: re.
    mem w (Concat r1 r2) ->
      exists k: int.
        0 <= k <= length w /\
        mem w[..k] r1 /\ mem w[k..] r2 *)

(*@ lemma concat_split:
  forall w: char seq. forall r1 r2: re. forall i j k: int.
    0 <= i <= k <= j <= length w ->
      mem w[i..k] r1 ->
      mem w[k..j] r2 ->
      mem w[i..j] (Concat r1 r2) *)

(*@ lemma extseq:
  forall w: char seq.
    let z: int = 0 in
    let n: int = length w in
    w[z..n] = w *)


type ckt =
  | CInit of int
  | CCat  of re * ckt
  | CStep of int * re * ckt

(*@ predicate exec_ck (ck: ckt) (w: char seq) (j: int) =
      match (ck: ckt) with
      | CInit n      -> j = n
      | CCat  r ck   ->
          exists i. j <= i <= length w /\ mem w[j..i] r /\ exec_ck ck w i
      | CStep i r ck -> i < j &&
          exists i. j <= i <= length w /\ mem w[j..i] r /\ exec_ck ck w i *)

exception Exit

let accept (r0: re) (s: word) : bool =
  let (n: int) = len s in
  let rec (a: re -> int -> ckt -> (int -> unit) -> unit) =
    (fun (r: re) (i: int) ((ck: ckt) [@ghost])
         ((k: int -> unit)
           [@gospel "u = k j
                     requires mem s[i..j] r
                     requires i <= j <= n
                     ensures  not exec_ck ck s j
                     raises   Exit -> mem s r0"]) ->
      match (r: re) with
      | Empty -> ()
      | Epsilon -> k i
      | Char c ->
          if i < n then
            let (si: char) = nth s i in
            if si = c then k (i + 1)
      | Alt (r1, r2) ->
          a r1 i ck k;
          a r2 i ck k
      | Concat (r1, r2) ->
          let ((ck2: ckt) [@ghost]) = CCat (r2, ck) in
          let (k2: int -> unit) = fun (j: int) -> a r2 j ck k in
          a r1 i ck2 k2
      | Star r1 ->
          let ((ck2: ckt) [@ghost]) = CStep (i, r, ck) in
          let (k2: int -> unit) = fun (j: int) -> if i < j then a r j ck k in
          k i;
          a r1 i ck2 k2)
    [@gospel "requires 0 <= i <= n
              ensures  not exec_ck (CCat r ck) s i
              raises   Exit -> mem s r0"]
  in
  let ((ck: ckt) [@ghost]) = CInit n in
  try
    let (k: int -> unit) = fun (j: int) -> if j = n then raise Exit in
    a r0 0 ck k;
    false
  with Exit -> true
(*@ requires true
    ensures  result <-> mem s r0 *)
