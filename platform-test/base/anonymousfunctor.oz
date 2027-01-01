%%%
%%% The error for a functor without a name where a statement is expected
%%%

functor
import
   Compiler
export
   Return
define
   %% The messages of the compiler for VS
   fun {Messages VS}
      E = {New Compiler.engine init()}
      I = {New Compiler.interface init(E)}
   in
      {E enqueue(setSwitch(threadedqueries false))}
      {E enqueue(feedVirtualString(VS))}
      {I sync()}
      {Map {I getMessages($)}
       fun {$ M}
          case M of error(...) then M.msg
          [] warn(...) then M.msg
          else M end
       end}
   end

   Return =
   anonymousFunctor(
      [statement(equal(fun {$}
                          {Messages 'functor export x:X define X=1 end'}
                       end
                       ['anonymous functor used as a statement'])
                 keys:[compiler])
       named(equal(fun {$}
                      {Messages 'declare functor F export x:X define X=1 end'}
                   end
                   nil)
             keys:[compiler])
       expression(equal(fun {$}
                           {Functor.is {Compiler.evalExpression
                                        'functor export x:X define X=1 end'
                                        env _}}
                        end
                        true)
                  keys:[compiler])])
end
