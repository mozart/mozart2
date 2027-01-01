%%%
%%% List comprehensions in code compiled for the debugger (this folder is
%%% compiled with -g).
%%%

functor
export
   Return
define
   fun lazy {From N} N|{From N+1} end

   Return =
   listComprehensionDebug(
      [simple(equal(fun {$} [A suchthat A in [1 2 3]] end
                    [1 2 3])
              keys:[listComprehensions debug])
       conditions(equal(fun {$}
                           [A+B if A \= 2 suchthat A in 1..3 if A > 1
                            suchthat B in 1..3 ; 2 if B < 3]
                        end
                        [4])
                  keys:[listComprehensions debug])
       generators(equal(fun {$}
                           [A suchthat A in 1 ; A < 10 ; A * 2]
                        end
                        [1 2 4 8])
                  keys:[listComprehensions debug])
       outputs(equal(fun {$}
                        [a:A b:B suchthat A in 1..2 B in {From 5}]
                     end
                     '#'(a:[1 2] b:[5 6]))
               keys:[listComprehensions debug])
       isLazy(equal(fun {$}
                       {List.take thread [A suchthat lazy A from fun {$} 1 end] end 2}
                    end
                    [1 1])
              keys:[listComprehensions debug])
       record(equal(fun {$}
                       [F#A suchthat F:A in r(a:1 b:2)]
                    end
                    [a#1 b#2])
              keys:[listComprehensions debug])
       body(equal(fun {$} C = {NewCell 0} in
                     _ = [A suchthat A in 1..4 do C := @C + A]
                     @C
                  end
                  10)
            keys:[listComprehensions debug])])
end
