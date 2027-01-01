%%%
%%% Finite domain constraint syntax is not supported by Mozart2: the compiler
%%% must report a normal compile error instead of crashing.
%%%

functor

import
   Compiler

export
   Return

define
   %% Compile Code with a fresh engine; return true if an error was reported.
   fun {HasErrors Code}
      E = {New Compiler.engine init}
      I = {New Compiler.interface init(E auto)}
   in
      {E enqueue(setSwitch(showdeclares false))}
      {E enqueue(setSwitch(threadedqueries false))}
      {E enqueue(feedVirtualString(Code))}
      {I sync()}
      {I hasErrors($)}
   end

   Cases = ['X =: Y + 1' 'X \\=: Y' 'X <: Y' 'X >: Y' 'X =<: Y' 'X >=: Y'
            'X :: 0#10' '[X Y] ::: 0#10'
            'B = (X =: Y + 1)' 'B = (X \\=: Y)' 'B = (X <: Y)'
            'B = (X >: Y)' 'B = (X =<: Y)' 'B = (X >=: Y)'
            'B = (X :: 0#10)' 'B = ([X Y] ::: 0#10)']

   Return =
   fdSyntax([constructs(proc {$}
                           {ForAll Cases
                            proc {$ C}
                               {HasErrors 'declare X Y B in '#C} = true
                            end}
                        end
                        keys: [compiler fd])
             stillAlive(proc {$}
                           {HasErrors 'declare X in X = 1'} = false
                        end
                        keys: [compiler fd])])
end
