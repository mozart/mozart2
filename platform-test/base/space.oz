%%% Behaviour of Space.inject, Space.waitStable and System.nbSusps

functor

import
   Space
   System

export
   Return

define

   %% Blocks until the thread T is in the state State
   proc {WaitState T State}
      if {Thread.state T} \= State then
         {Thread.preempt {Thread.this}}
         {WaitState T State}
      end
   end

   proc {WaitBlocked T}
      {WaitState T blocked}
   end

   %% Label of the exception raised by P (of E in error(E ...)), or none
   fun {RaisedKernel P}
      try {P} none
      catch error(kernel(L ...) ...) then L
      [] error(E ...) then {Label E}
      [] E then {Label E}
      end
   end

   Return =
   space([
          injectStable(proc {$}
                          S={Space.new proc {$ X} skip end}
                       in
                          {Space.askVerbose S} = succeeded(entailed)
                          %% The space is stable: injecting makes it run again
                          {Space.inject S proc {$ X} X=1 end}
                          {Space.askVerbose S} = succeeded(entailed)
                          {Space.merge S} = 1
                       end
                       keys:[space inject])

          injectStuck(proc {$}
                         S={Space.new proc {$ X} skip end}
                      in
                         {Space.askVerbose S} = succeeded(entailed)
                         %% A thread that blocks on a local variable: stuck
                         {Space.inject S proc {$ X} Y in
                                            X=a(Y)
                                            thread {Wait Y} end
                                         end}
                         {Space.askVerbose S} = succeeded(stuck)
                         %% And again, it wakes up the thread
                         {Space.inject S proc {$ X} X.1=b end}
                         {Space.askVerbose S} = succeeded(entailed)
                         {Space.merge S} = a(b)
                      end
                      keys:[space inject])

          injectPendingAsk(proc {$}
                              S={Space.new proc {$ X} X=1 end}
                              A
                           in
                              {Space.ask S} = succeeded
                              {Space.inject S
                               proc {$ X}
                                  {For 1 100000 1 proc {$ _} skip end}
                                  X=2
                               end}
                              %% An ask after the injection waits for the new
                              %% state of the space, not the old succeeded
                              A = thread {Space.ask S} end
                              {Wait A}
                              A = failed
                           end
                           keys:[space inject ask])

          injectFail(proc {$}
                        S={Space.new proc {$ X} X=1 end}
                     in
                        {Space.ask S} = succeeded
                        {Space.inject S proc {$ X} X=2 end}
                        {Space.ask S} = failed
                        %% Injecting into a failed space does nothing
                        {Space.inject S proc {$ X} raise notRun end end}
                        {Space.ask S} = failed
                        {Space.inject S proc {$ X} X=1 end}
                        {Space.ask S} = failed
                     end
                     keys:[space inject failure])

          injectFailedFromStart(proc {$}
                                   S={Space.new proc {$ X} fail end}
                                in
                                   {Space.ask S} = failed
                                   {Space.inject S proc {$ X} X=1 end}
                                   {Space.ask S} = failed
                                end
                                keys:[space inject failure])

          injectKilled(proc {$}
                          S={Space.new proc {$ X} skip end}
                       in
                          {Space.kill S}
                          {Space.inject S proc {$ X} X=1 end}
                          {Space.ask S} = failed
                       end
                       keys:[space inject kill])

          injectMerged(proc {$}
                          S={Space.new proc {$ X} X=1 end}
                       in
                          {Space.merge S} = 1
                          {RaisedKernel
                           proc {$} {Space.inject S proc {$ X} skip end} end}
                          = spaceMerged
                       end
                       keys:[space inject merge])

          injectType(proc {$}
                        S={Space.new proc {$ X} skip end}
                     in
                        {RaisedKernel proc {$} {Space.inject S 1} end}
                        = type
                        {RaisedKernel
                         proc {$} {Space.inject S proc {$ X Y} skip end} end}
                        = type
                        {RaisedKernel
                         proc {$} {Space.inject 1 proc {$ X} skip end} end}
                        = type
                        {Space.ask S} = succeeded
                     end
                     keys:[space inject type])

          injectAdmissible(proc {$}
                              SV
                              S={Space.new
                                 proc {$ X}
                                    %% S is the current space: not admissible
                                    X = {RaisedKernel
                                         proc {$}
                                            {Space.inject SV proc {$ _} skip end}
                                         end}
                                 end}
                           in
                              SV=S
                              {Space.ask S} = succeeded
                              {Space.merge S} = spaceAdmissible
                           end
                           keys:[space inject])

          waitStable(proc {$}
                        S={Space.new proc {$ X} Y in
                                        thread
                                           {For 1 100000 1 proc {$ _} skip end}
                                           Y=1
                                        end
                                        {Space.waitStable}
                                        X = {IsDet Y}
                                     end}
                     in
                        {Space.merge S} = true
                     end
                     keys:[space waitStable])

          waitStableStuck(proc {$}
                             S={Space.new proc {$ X} Z in
                                             thread {Wait Z} end
                                             {Space.waitStable}
                                             X=done
                                          end}
                          in
                             {Space.askVerbose S} = succeeded(stuck)
                             {Space.merge S} = done
                          end
                          keys:[space waitStable])

          waitStableThenChoose(proc {$}
                                  S={Space.new proc {$ X}
                                                  {Space.waitStable}
                                                  X = {Space.choose 2}
                                               end}
                               in
                                  %% waitStable commits by itself: the space
                                  %% reports the two alternatives of choose
                                  {Space.ask S} = alternatives(2)
                                  {Space.commit S 2}
                                  {Space.merge S} = 2
                               end
                               keys:[space waitStable choose])

          waitStableDistributor(proc {$}
                                   S={Space.new
                                      proc {$ X} T in
                                         thread
                                            T={Thread.this}
                                            {Wait {Space.choose 2}}
                                         end
                                         {WaitBlocked T}
                                         X = {RaisedKernel Space.waitStable}
                                      end}
                                in
                                   {Space.ask S} = alternatives(2)
                                   {Space.commit S 1}
                                   {Space.merge S} = spaceDistributor
                                end
                                keys:[space waitStable choose])

          waitStableTopLevel(proc {$}
                                Done
                                T
                             in
                                thread
                                   T={Thread.this}
                                   {Space.waitStable}
                                   Done=unit
                                end
                                %% The top-level space is never stable
                                {WaitBlocked T}
                                {Delay 100}
                                {IsFree Done true}
                                {Thread.terminate T}
                             end
                             keys:[space waitStable])

          nbSusps(proc {$}
                     X
                     T1 T2
                  in
                     {System.nbSusps X} = 0
                     thread T1={Thread.this} {Wait X} end
                     {WaitBlocked T1}
                     {System.nbSusps X} = 1
                     thread T2={Thread.this} {Wait X} end
                     {WaitBlocked T2}
                     {System.nbSusps X} = 2
                     %% A read-only view of X is not a suspension
                     {System.nbSusps !!X} = 2
                     X=unit
                     {System.nbSusps X} = 0
                     {System.nbSusps 1} = 0
                     {System.nbSusps f(_)} = 0
                  end
                  keys:[system nbSusps])

          nbSuspsTerminated(proc {$}
                               X
                               T
                            in
                               thread T={Thread.this} {Wait X} end
                               {WaitBlocked T}
                               {System.nbSusps X} = 1
                               {Thread.terminate T}
                               {WaitState T terminated}
                               {System.nbSusps X} = 0
                            end
                            keys:[system nbSusps])
         ])
end
