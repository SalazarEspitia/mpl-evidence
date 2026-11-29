(* Fork PR #1 (decheck memset). Any program will do: compiled with
 * `-debug-runtime true`, main memsets an 8 GB table at startup (killed by
 * the 2 GB watchdog); fixed, it peaks at a few MB. *)
val () = print (String.concatWith "|" (CommandLine.arguments ()) ^ "  procs=" ^ Int.toString (MLton.Parallel.numberOfProcessors) ^ "\n")
