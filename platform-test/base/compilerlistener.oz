%%%
%%% Listeners can register with a compiler engine while it runs queries.
%%%
%%% register used to take the registration lock and then the queue lock, and
%%% the thread that runs the queries the other way round: when a time slice
%%% ended between the two, both blocked for ever.  The Oz Programming
%%% Interface then sometimes started without a compiler.
%%%

functor
import
   Compiler
export
   Return
define
   N = 20000

   proc {RegisterWhileBusy}
      Engine = {New Compiler.engine init()}
      Registered Ran
   in
      thread
         for I in 1..N do
            {Engine enqueue(setMaxNumberOfErrors(17))}
            if I mod 100 == 0 then {Wait {Engine enqueue(ping($))}} end
         end
         Ran = unit
      end
      thread
         for _ in 1..N do P = {NewPort _} in
            {Engine register(P)}
            {Engine unregister(P)}
         end
         Registered = unit
      end
      {WaitOr {Alarm 60000} thread {Wait Ran} {Wait Registered} unit end}
      true = {IsDet Ran}
      true = {IsDet Registered}
   end

   Return = compilerListener([registerWhileBusy(RegisterWhileBusy
                                                keys:[compiler])])
end
