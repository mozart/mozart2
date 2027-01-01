%% Effective time slice of a thread whose calls are far apart.
%%
%%   Latency.ozf MODE N SAMPLES
%%
%% The VM may only preempt a thread at a call.  A hog thread loops on one
%% long native operation per call, of size N:
%%   tuple   unify two fresh tuples of N variables ({MakeTuple f N} twice)
%%   bigint  multiply an integer of about N decimal digits by itself
%%   string  {Atom.toString A} for an atom of N characters
%% (Each must do fresh work every time: unifying or comparing the same two
%% structures again is free, as the VM shares them once found equal.)
%%
%% The main thread busy-loops on the clock: any jump of more than 20 us is a
%% time slice of the hog.  It records SAMPLES of them, ideally about 1 ms.
functor
import
   Application System
   BootTime at 'x-oz://boot/Time'
define
   [ModeS NS SamplesS] = {Application.getArgs plain}
   Mode = {String.toAtom ModeS}
   N = {String.toInt NS}
   Samples = {String.toInt SamplesS}

   fun {Now} {BootTime.getMonotonicTime} end

   Big = {Pow 10 N} - 1
   BigAtom = {String.toAtom {Map {List.make N} fun {$ _} &a end}}

   proc {Step}
      case Mode
      of tuple then {MakeTuple f N} = {MakeTuple f N}
      [] bigint then _ = Big * Big
      [] string then _ = {Atom.toString BigAtom}
      end
   end

   %% Cost of one step, alone
   proc {Rep K} if K > 0 then {Step} {Rep K-1} end end
   Reps = 20
   {Step}
   T0 = {Now}
   {Rep Reps}
   StepNs = ({Now} - T0) div Reps

   %% The hog: one step and two calls (Step, Hog) per iteration
   Steps = {NewCell 0}
   proc {Hog} {Step} Steps := @Steps + 1 {Hog} end
   thread {Hog} end

   fun {Gaps K Prev}
      T = {Now}
   in
      if T - Prev > 20000 then
         if K == 1 then [T - Prev] else (T - Prev) | {Gaps K-1 T} end
      else
         {Gaps K T}
      end
   end
   Gs = {Sort {Gaps Samples+1 {Now}}.2 Value.'<'}   % drop the hog's start
   fun {Us X} X div 1000 end
in
   {System.showInfo Mode#' N='#N#' step='#{Us StepNs}#'us'
    #' slice median='#{Us {Nth Gs (Samples+1) div 2}}#'us'
    #' max='#{Us {List.last Gs}}#'us'
    #' (hog steps '#@Steps#')'}
   {Application.exit 0}
end
