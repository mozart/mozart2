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

           %% Inter-space need: binding or waiting on a variable global to
           %% a space makes it needed in its home space, where its by-need
           %% computation runs.  The space then sees the value computed.
           spaceWait(proc {$}
                        X={ByNeed fun {$} 42 end}
                        S={Space.new proc {$ R} {Wait X} R=X end}
                     in
                        {Space.ask S} = succeeded
                        X = 42
                        {Space.merge S} = 42
                     end
                     keys:[byneed space wait]
                     timeout:5000)

           spaceSameValue(proc {$}
                             X={ByNeed fun {$} 42 end}
                             S={Space.new proc {$ R} X=42 R=X end}
                          in
                             {Space.ask S} = succeeded
                             X = 42
                             {Space.merge S} = 42
                          end
                          keys:[byneed space]
                          timeout:5000)

           spaceNested(proc {$}
                          X={ByNeed fun {$} 42 end}
                          S={Space.new proc {$ R}
                                          S2={Space.new proc {$ _} X=1 end}
                                       in
                                          R={Space.ask S2}
                                       end}
                       in
                          {Space.ask S} = succeeded
                          {Space.merge S} = failed
                          X = 42
                       end
                       keys:[byneed space]
                       timeout:5000)

           spaceLocalHome(proc {$}   % X is local to S, global to S2 and S3
                             S={Space.new
                                proc {$ R}
                                   X={ByNeed fun {$} 42 end}
                                   S2={Space.new proc {$ _} X=1 end}
                                   S3={Space.new proc {$ _} X=42 end}
                                in
                                   R={Space.ask S2}#{Space.ask S3}#X
                                end}
                          in
                             {Space.ask S} = succeeded
                             {Space.merge S} = failed#succeeded#42
                          end
                          keys:[byneed space]
                          timeout:5000)

           spaceNestedStructure(proc {$}
                                   X={ByNeed fun {$} 42 end}
                                   Y={ByNeed fun {$} 42 end}
                                   S1={Space.new proc {$ _} f(g(X))=f(g(1)) end}
                                   S2={Space.new proc {$ R} R=(f(Y)==f(42)) end}
                                in
                                   {Space.ask S1} = failed
                                   {Space.ask S2} = succeeded
                                   {Space.merge S2} = true
                                   X = 42
                                   Y = 42
                                end
                                keys:[byneed space equality]
                                timeout:5000)

           spaceFuture(proc {$}
                          X={ByNeedFuture fun {$} 42 end}
                          S={Space.new proc {$ _} X=1 end}
                       in
                          {Space.ask S} = failed
                          X = 42
                       end
                       keys:[byneed future space]
                       timeout:5000)

           spaceRaise(proc {$}   % the computation raises an exception
                         X={ByNeedFuture fun {$} raise boom end end}
                         S={Space.new proc {$ R}
                                         try X=1 R=no catch boom then R=caught end
                                      end}
                      in
                         {Space.ask S} = succeeded
                         {Space.merge S} = caught
                         try {Wait X} fail catch boom then skip end
                      end
                      keys:[byneed future space exception]
                      timeout:5000)

           spaceFail(proc {$}   % the computation fails in its home space
                        S={Space.new proc {$ R}
                                        X={ByNeed fun {$} fail 42 end}
                                     in
                                        R={Space.ask {Space.new proc {$ _} X=1 end}}
                                     end}
                     in
                        {Space.ask S} = failed
                     end
                     keys:[byneed space]
                     timeout:5000)

           %% A speculative binding must not drop the threads of other
           %% spaces that wait on the variable
           spaceGlobalWaiter(proc {$}
                                Y W S
                             in
                                thread {Wait Y} W=unit end
                                {Delay 100}
                                S={Space.new proc {$ _} Y=1 end}
                                {Delay 100}   % S binds Y speculatively
                                Y = 1
                                {Wait W}
                                {Space.ask S} = succeeded
                             end
                             keys:[space wait]
                             timeout:5000)
          ])
end
