%%%
%%% Authors:
%%%   Raphael Collet <raph@info.ucl.ac.be>
%%%
%%% Copyright:
%%%   Raphael Collet, 2003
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
   Space

export
   Return

define
   Return =
   byneed([
           byneed(proc {$}
                     X Y={ByNeed fun {$} X end}
                  in
                     {Delay 500}
                     {ForAll [X Y] proc {$ Z}
                                      {Value.status Z} = free
                                      {IsNeeded Z} = false
                                   end}
                     {Value.makeNeeded Y}   % makes Y needed
                     {IsNeeded Y} = true
                     true = (X == Y)
                     {IsNeeded X} = true    % X is needed because X=Y
                  end
                  keys:[byneed])

           wait(proc {$}
                   X Y Z
                in
                   {ForAll [X Y Z] proc {$ A} {IsNeeded A} = false end}
                   thread {Wait X} end
                   thread {Value.waitQuiet Y} end
                   thread {WaitNeeded Z} end
                   {Delay 500}
                   {IsNeeded X} = true    % Wait has made X needed
                   {IsNeeded Y} = false   % waitQuiet did not make Y needed
                   {IsNeeded Z} = false   % WaitNeeded did not make Z needed
                end
                keys:[byneed wait waitQuiet waitNeeded])

           lazy(proc {$}   %% lazy functions
                   fun lazy {Next X} X+1 end
                   A = {Next 42}
                in
                   {Delay 500}
                   {Value.status A} = free   % not triggered yet
                   {IsNeeded A} = false
                   {Wait A}                  % trigger now
                   A = 43
                end
                keys:[byneed lazy])

           det(proc {$}   %% determination makes needed
                  X
               in
                  {IsNeeded X} = false
                  X = 42
                  {IsNeeded X} = true
               end
               keys:[byneed det])

           space(proc {$}   %% inter-space need
                    X S
                 in
                    X={ByNeed fun {$} 42 end}
                    S={Space.new proc {$ R} X=1 end}
                    % the space must trigger X and fail
                    {Space.ask S} = failed
                    X=42
                 end
                 keys:[byneed space]
                 xfail:"inter-space need: binding a by-need variable inside a space does not trigger it, so the space is never failed (Space.ask blocks)"
                 timeout:5000)

           %% Equality tests and unifications wait on the variables they
           %% meet in nested structures, which makes them needed.
           eqNested(proc {$}
                       fun {BN V} {ByNeed fun {$} V end} end
                       fun {BF V} {ByNeedFuture fun {$} V end} end
                    in
                       true = (f(g(h({BN a}))) == f(g(h(a))))
                       true = (f(g(h({BF a}))) == f(g(h(a))))
                       true = (f({BF a} b {BN c}) == f(a b c))
                       false = (f({BF a} b {BN c}) == f(a b d))
                       true = ([1 2 {BF 3}] == [1 2 3])
                       true = ({AdjoinAt a b {BF a}} == a(b:a))
                       local X={BN a} in
                          true = (f(X) == f(a))
                          {IsNeeded X} = true
                          X = a
                       end
                    end
                    keys:[byneed future equality]
                    timeout:5000)

           neqNested(proc {$}
                        fun {BN V} {ByNeed fun {$} V end} end
                        fun {BF V} {ByNeedFuture fun {$} V end} end
                     in
                        false = (f(g({BN a})) \= f(g(a)))
                        true = (f({BF a} x {BN c}) \= f(a b c))
                        true = (f({BF a} b {BN c}) \= f(a b d))
                        false = ([1 {BF 2} {BN 3}] \= [1 2 3])
                     end
                     keys:[byneed future equality]
                     timeout:5000)

           unifyNested(proc {$}
                          fun {BN V} {ByNeed fun {$} V end} end
                          fun {BF V} {ByNeedFuture fun {$} V end} end
                       in
                          local F={BF a} in
                             f(F) = f(a)
                             F = a
                          end
                          local F={BF a} in
                             f(g(F) b) = f(g(a) b)
                             F = a
                          end
                          local F={BF a} in
                             try f(g(F)) = f(g(b)) fail
                             catch failure(...) then skip end
                             F = a
                          end
                          local X={BN a} in
                             f(g(X) X) = f(g(a) a)
                             X = a
                          end
                       end
                       keys:[byneed future unify]
                       timeout:5000)
          ])
end
