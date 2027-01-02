%%%
%%% The warnings of the static analysis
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

   fun {Warns Text VS}
      {Some {Messages VS}
       fun {$ M}
          {IsVirtualString M} andthen {VirtualString.toAtom M} == Text
       end}
   end

   Return =
   staticAnalysis(
      [%% the branch of andthen that returns false cannot run
       deadAndThen(equal(fun {$}
                            {Warns 'equality constraint failed'
                             'local X in X=2 true=(true andthen X==2) end'}
                         end
                         false)
                   keys:[compiler staticAnalysis])
       deadOrElse(equal(fun {$}
                           {Warns 'equality constraint failed'
                            'local X in X=2 false=(false orelse X==3) end'}
                        end
                        false)
                  keys:[compiler staticAnalysis])
       unknownAndThen(equal(fun {$}
                               {Warns 'equality constraint failed'
                                'proc {_ M N} true=(M==1 andthen N==2) end'}
                            end
                            false)
                      keys:[compiler staticAnalysis])
       unknownOrElse(equal(fun {$}
                              {Warns 'equality constraint failed'
                               'proc {_ M N} false=(M==1 orelse N==2) end'}
                           end
                           false)
                     keys:[compiler staticAnalysis])
       certainFailure(equal(fun {$}
                               {Messages 'true=(false andthen true)'} \= nil
                            end
                            true)
                      keys:[compiler staticAnalysis])
       guard(equal(fun {$}
                      {Warns 'boolean guard is always true'
                       'local X in X=2 true=(true andthen X==2) end'}
                   end
                   true)
             keys:[compiler staticAnalysis])
       %% a branch that may run is still analysed
       liveBranch(equal(fun {$}
                           {Warns 'equality constraint failed'
                            'proc {_ B} X in X=1 if B then X=2 end end'}
                        end
                        true)
                  keys:[compiler staticAnalysis])
       afterDeadBranch(equal(fun {$}
                                {Warns 'equality constraint failed'
                                 'local X in X=1 if true then skip else X=3 end X=2 end'}
                             end
                             true)
                       keys:[compiler staticAnalysis])])
end
