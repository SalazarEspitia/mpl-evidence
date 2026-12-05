(* probe-stub.sml: Probe.examine is a stub here (it reads headers only in a probe build of the runtime). *)
structure Probe =
struct
  val available = false
  fun examine (_: int array) : Int64.int = ~1
end
