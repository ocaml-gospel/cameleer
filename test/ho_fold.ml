type t = Leaf | Node of t * int * t

(*@ function size (t: t) : integer = match t with
      | Leaf -> 0
      | Node l _ r -> size l + 1 + size r *)

let rec fold ((f : int -> int -> int) [@gospel "r = f acc x ensures r >= acc"])
             (t: t) (acc: int) : int =
  match (t : t) with
  | Leaf -> acc
  | Node (l, x, r) ->
      let (a1: int) = fold f l acc in
      let (a2: int) = f a1 x in
      fold f r a2
(*@ requires true
    ensures result >= acc *)

let count (t: t) : int =
  let (f: int -> int -> int) = fun (a: int) (_x: int) -> a + 1 in
  fold f t 0
(*@ requires true
    ensures result >= 0 *)
