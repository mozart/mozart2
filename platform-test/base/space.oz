%%% Behaviour of Space.inject, Space.waitStable, System.nbSusps, and of the
%%% stability of spaces whose threads wait on global variables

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

   proc {WaitEntailed S}
      if {Space.askVerbose S} \= succeeded(entailed) then
         {Thread.preempt {Thread.this}}
         {WaitEntailed S}
      end
   end

   %% Status of the space S once it no longer runs: suspended(_) or stable
   fun {WaitSuspended S}
      V={Space.askVerbose S}
   in
      {Wait V}
      V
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

          %% A thread that waits on a variable global to its space makes the
          %% space suspended, not stable (as in Mozart 1)
          globalWaitAsk(proc {$}
                           G A
                           S={Space.new proc {$ X} {Wait G} X=G end}
                        in
                           {Label {WaitSuspended S}} = suspended
                           A = thread {Space.ask S} end
                           {Delay 50}
                           {IsFree A true}
                           G=1
                           {Wait A}
                           A = succeeded
                           {Space.askVerbose S} = succeeded(entailed)
                           {Space.merge S} = 1
                        end
                        keys:[space ask stability])

          globalWaitAskVerbose(proc {$}
                                  G
                                  S={Space.new proc {$ X} {Wait G} X=G end}
                                  V
                               in
                                  suspended(V) = {WaitSuspended S}
                                  {IsFree V true}
                                  G=1
                                  {Wait V}
                                  V = succeeded(entailed)
                                  {Space.askVerbose S} = succeeded(entailed)
                                  {Space.merge S} = 1
                               end
                               keys:[space askVerbose stability])

          %% The space does not report a status before it is suspended
          globalWaitOldStatus(proc {$}
                                 G
                                 S={Space.new proc {$ X}
                                                 {For 1 10000 1 proc {$ _} skip end}
                                                 {Wait G}
                                                 X=G
                                              end}
                                 V={Space.askVerbose S}
                              in
                                 {Wait V}
                                 {Label V} = suspended
                                 G=1
                                 {Space.ask S} = succeeded
                                 {Space.merge S} = 1
                              end
                              keys:[space askVerbose stability])

          globalWaitMerge(proc {$}
                             G
                             S={Space.new proc {$ X} {Wait G} X=G end}
                             X
                          in
                             {Label {WaitSuspended S}} = suspended
                             X = {Space.merge S}
                             {IsFree X true}
                             G=1
                             {Wait X}
                             X = 1
                          end
                          keys:[space merge stability])

          globalWaitNested(proc {$}
                              G
                              S={Space.new
                                 proc {$ X}
                                    C={Space.new proc {$ Y} {Wait G} Y=1 end}
                                 in
                                    X={Space.ask C}
                                 end}
                           in
                              {Label {WaitSuspended S}} = suspended
                              G=1
                              {Space.ask S} = succeeded
                              {Space.askVerbose S} = succeeded(entailed)
                              {Space.merge S} = succeeded
                           end
                           keys:[space ask stability])

          %% The variable stays global when a thread of the space waits on
          %% it: binding it in the space is speculative
          globalWaitThenBind(proc {$}
                                G
                                S={Space.new
                                   proc {$ X}
                                      thread {Wait G} end
                                      {For 1 10000 1 proc {$ _} skip end}
                                      G=1
                                      X=done
                                   end}
                             in
                                {Label {WaitSuspended S}} = suspended
                                {IsFree G true}
                                G=1
                                {Space.askVerbose S} = succeeded(entailed)
                                {Space.merge S} = done
                             end
                             keys:[space stability situatedness])

          globalWaitStable(proc {$}
                              G
                              S={Space.new proc {$ X}
                                              thread {Wait G} end
                                              {Space.waitStable}
                                              X=done
                                           end}
                           in
                              {Label {WaitSuspended S}} = suspended
                              G=1
                              {Space.ask S} = succeeded
                              {Space.merge S} = done
                           end
                           keys:[space waitStable stability])

          %% A thread that waits on several global variables suspends on a
          %% local control variable: the space is reported stuck (Mozart 1:
          %% suspended), and reports its new status when one of them is
          %% bound.
          globalWaitOr(proc {$}
                          G H
                          S={Space.new proc {$ X} {WaitOr G H} X=done end}
                          T
                       in
                          T = thread {Space.askVerbose S} end
                          {Wait T}
                          T = succeeded(stuck)
                          G=1
                          %% The space runs again: wait for its new status
                          {WaitEntailed S}
                          {Space.ask S} = succeeded
                          {Space.merge S} = done
                       end
                       keys:[space stability])

          %% Merging a failed space fails, also once its threads are gone
          mergeFailed(proc {$}
                         S={Space.new proc {$ X} fail end}
                      in
                         {Space.ask S} = failed
                         {Delay 20}
                         {RaisedKernel proc {$} {Space.merge S _} end} = failure
                      end
                      keys:[space merge])

          mergeFailedNested(proc {$}
                               S={Space.new
                                  proc {$ X}
                                     T={Space.new proc {$ Y} fail end}
                                  in
                                     {Space.ask T} = failed
                                     {Delay 20}
                                     X={Space.merge T}
                                  end}
                            in
                               {Space.ask S} = failed
                            end
                            keys:[space merge])

          mergeKilled(proc {$}
                         S={Space.new proc {$ X} {Wait X} end}
                      in
                         {Space.kill S}
                         {RaisedKernel proc {$} {Space.merge S _} end} = failure
                      end
                      keys:[space merge kill])

          %% Killing a space that does not run (it is failed or blocked)
          %% does not change the stability of its parent
          killFailedNested(proc {$}
                              S={Space.new
                                 proc {$ X}
                                    T={Space.new proc {$ Y} fail end}
                                 in
                                    {Space.ask T} = failed
                                    {Space.kill T}
                                    {Space.kill T}
                                    X=done
                                 end}
                           in
                              {Space.askVerbose S} = succeeded(entailed)
                              {Space.merge S} = done
                           end
                           keys:[space kill stability])

          killBlockedNested(proc {$}
                               S={Space.new
                                  proc {$ X}
                                     T={Space.new proc {$ Y} {Wait Y} end}
                                  in
                                     {Space.ask T} = succeeded
                                     {Space.kill T}
                                     X=done
                                  end}
                            in
                               {Space.askVerbose S} = succeeded(entailed)
                               {Space.merge S} = done
                            end
                            keys:[space kill stability])
         ])
end
