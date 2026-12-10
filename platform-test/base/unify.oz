functor
import
   VM
export
   Return
define
   Return = unify([vmlist(proc {$}
			     try
				{VM.list} = unit
				fail
			     catch failure(debug:d(info:[eq(unit _)] ...) ...) then
				skip
			     end
			  end
			  keys:[unify])
                   order(proc {$}
			    fun {Const X} [1 2 X] end
			 in
			    try
			       {Const 1} = {Const 2}
			       fail
			    catch failure(debug:d(info:[eq(1 2)] ...) ...) then
			       skip
			    end
			 end
			 keys:[unify])

		   %% A test or a unification that suspends on a variable nested
		   %% in a structure must wait for that variable, not for the
		   %% whole structures: these used to block forever (== and \=),
		   %% or crash the emulator (= with a read-only).
		   suspendNested(proc {$}
				    X Y Z F
				 in
				    thread {Delay 100} X=a Y=b Z=c end
				    true = (f(g(X) Y) == f(g(a) b))
				    false = (f(Z [1 Y]) \= f(c [1 b]))
				    thread {Delay 100} F=a end
				    f(g(!!F) b) = f(g(a) b)
				 end
				 keys:[unify equality suspension]
				 timeout:5000)

		   suspendNestedSeveral(proc {$}
					   Xs=[_ _ _ _]
					   Ys={Map Xs fun {$ X} !!X end}
					in
					   thread
					      {Delay 100}
					      {List.forAllInd Xs proc {$ I X} X=I end}
					   end
					   true = (h(Ys Xs) == h([1 2 3 4] [1 2 3 4]))
					   h(Ys) = h([1 2 3 4])
					   false = (h(Ys Xs) == h([1 2 3 4] [1 2 3 5]))
					end
					keys:[unify equality suspension]
					timeout:5000)
		  ])
end
