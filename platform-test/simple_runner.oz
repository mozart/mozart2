%%%
%%% Authors:
%%%   Benoit Daloze
%%%
%%% Copyright:
%%%   Benoit Daloze, 2014
%%%
%%% Last change:
%%%   $Date$ by $Author$
%%%   $Revision$
%%%
%%% This file is part of Mozart, an implementation
%%% of Oz 3
%%%    http://www.mozart-oz.org
%%%
%%% See the file "LICENSE" or
%%%    http://www.mozart-oz.org/LICENSE.html
%%% for information on usage and redistribution
%%% of this file, and for a DISCLAIMER OF ALL
%%% WARRANTIES.
%%%
functor
import
   Application
   System(showInfo:Info)
   Pickle
   Module
   Compiler
define
   fun {CompileFile File}
      BatchCompiler = {New Compiler.engine init}
      UI = {New Compiler.interface init(BatchCompiler auto)}
      R
   in
      {Info 'Compiling '#File#' ...'}
      {BatchCompiler enqueue(setSwitch(showdeclares false))}
      {BatchCompiler enqueue(setSwitch(threadedqueries false))}
      {BatchCompiler enqueue(setSwitch(expression true))}
      {BatchCompiler enqueue(feedFile(File return(result:R)))}
      {UI sync()}
      if {UI hasErrors($)} then
	 {Application.exit 1}
	 unit
      else
	 R
      end
   end

   proc {NewLine}
      {Info ''}
   end

   fun {TestProcedure TestDesc}
      Test = TestDesc.1
   in
      if {IsProcedure Test} then
	 case {Procedure.arity Test}
	 of 0 then Test
	 [] 1 then proc {$} {Test} = true end
	 end
      else
	 case Test
	 of entailed(P) then P   % P must terminate without failing
	 [] stuck(P) then        % P must block
	    proc {$}
	       Done
	    in
	       thread
		  try {P} Done = true catch _ then Done = true end
	       end
	       {Delay 300}
	       if {IsDet Done} then raise notStuck end end
	    end
	 [] equal(F Expected) then
	    proc {$}
	       {F} = Expected
	    end
	 end
      end
   end

   %% A test group is a record whose first field is a list of tests:
   %% group([t1(...) t2(...)]).  It is replaced by its tests.
   fun {Expand Tests}
      {FoldR Tests
       fun {$ T Acc}
	  case {CondSelect T 1 unit}
	  of Ts=_|_ then {Append {Expand Ts} Acc}
	  else T|Acc
	  end
       end nil}
   end

   TestFiles = {Application.getArgs plain}

   %% A test that blocks would end the program as if all tests had passed,
   %% since the VM stops when no thread can run.  This thread keeps it
   %% running, and fails if the tests take too long.
   thread
      {Delay 600000}
      {Info 'Timeout: a test is blocked or too slow'}
      {Application.exit 1}
   end

   %% Time given to one test before it counts as blocked, in milliseconds.
   %% A test can ask for more with a field timeout:Ms.
   DefaultTimeout = 120000

   %% Run a test in its own thread.  Returns ok, failed(E) or timeout.
   fun {RunTest Test Timeout}
      Result
   in
      thread
         Result = try {Test} ok catch E then failed(E) end
      end
      {WaitOr Result {Alarm Timeout}}
      if {IsDet Result} then Result else timeout end
   end

   fun {Short X}
      {Value.toVirtualString X 5 10}
   end

   %% A test with a field xfail:Reason documents a known bug: it must fail.
   %% If it passes, the bug is fixed and the xfail must be removed.
   Failures = {NewCell 0}
   Counts = {Dictionary.new}
   proc {Count Outcome}
      {Dictionary.put Counts Outcome {Dictionary.condGet Counts Outcome 0}+1}
   end

   for File in TestFiles do
      CompiledFunctor = if {List.last File} == &f then
			   {Pickle.load File}
			else
			   {CompileFile File}
			end
      Applied = {Module.apply [CompiledFunctor]}.1
      Return = Applied.return
      TestCase = {Label Return}
      Tests = {Expand if {IsList Return.1} then Return.1 else [Return] end}
   in
      {Info 'Testing '#TestCase}

      for Test in Tests do
	 Result = {RunTest {TestProcedure Test}
		   {CondSelect Test timeout DefaultTimeout}}
	 XFail = {CondSelect Test xfail unit}
	 Outcome = if XFail == unit then
		      case Result of ok then 'OK'
		      [] failed(E) then 'FAIL'#{Short E}
		      [] timeout then 'FAIL'#'timeout (blocked)'
		      end
		   else
		      case Result of ok then 'XPASS'#XFail
		      [] failed(E) then 'XFAIL'#(XFail#' -- got '#{Short E})
		      [] timeout then 'XFAIL'#(XFail#' -- got a timeout')
		      end
		   end
	 Kind = case Outcome of K#_ then K else Outcome end
      in
	 {Count Kind}
	 case Kind of 'FAIL' then Failures := @Failures + 1
	 [] 'XPASS' then Failures := @Failures + 1
	 else skip end
	 {Info {Label Test}#': '#case Outcome of K#M then K#' '#M else Outcome end}
      end
      {NewLine}
   end

   {Info {FoldL {Dictionary.entries Counts}
	  fun {$ Acc K#N} Acc#K#': '#N#'  ' end 'Summary: '}}
   if @Failures > 0 then
      {Application.exit 1}
   end
   {Application.exit 0}
end
