(* tests/model-holes-20261222/common/addr.sml (2026-12-22): see addr.c. *)
structure Addr =
struct
  val ofArr = _import "mh_addr" public: int array -> Word64.word;
  val stateOf = _import "mh_state" public: int array -> Word64.word;
  fun hex (w: Word64.word) = "0x" ^ Word64.toString w
  (* "depth D, pin P (unpin depth U), suspect S" from mh_state's word *)
  fun show (w: Word64.word) =
    let fun bits sh m = Word64.toInt (Word64.andb (Word64.>> (w, Word.fromInt sh), Word64.fromInt m))
    in if bits 0 1 = 1 then "forwarded"
       else "depth " ^ Int.toString (bits 16 255)
            ^ (case bits 1 3 of 0 => ", not pinned" | 2 => ", PIN_DOWN at " ^ Int.toString (bits 8 255)
                               | 3 => ", PIN_ANY at " ^ Int.toString (bits 8 255) | _ => ", pin ?")
            ^ (if bits 3 1 = 1 then ", suspect" else "")
    end
end
