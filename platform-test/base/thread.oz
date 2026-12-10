%%%
%%% Authors:
%%%   Michael Mehl (mehl@dfki.de)
%%%
%%% Copyright:
%%%   Michael Mehl, 1998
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

export
   Return

define
   %% Polls F every 10 ms until it returns true (the test timeout bounds it)
   proc {WaitUntil F}
      if {F} then skip else {Delay 10} {WaitUntil F} end
   end

   %% Starts a thread that increments a cell forever; returns the thread
   proc {StartLoop C ?T}
      proc {Loop} C := @C + 1 {Loop} end
   in
      thread T={Thread.this} {Loop} end
      {Wait T}
   end

   proc {Terminate T}
      {Thread.terminate T}
      {WaitUntil fun {$} {Thread.state T} == terminated end}
   end

   Return=
   'thread'([
             suspendLoop(proc {$}
                            C={NewCell 0}
                            T={StartLoop C}
                            N
                         in
                            {WaitUntil fun {$} @C > 0 end}
                            {Thread.isSuspended T} = false
                            {Thread.suspend T}
                            {Thread.isSuspended T} = true
                            %% Suspended, but neither blocked nor terminated
                            {Thread.state T} = runnable
                            N=@C
                            {Delay 200}
                            @C = N
                            {Thread.resume T}
                            {Thread.isSuspended T} = false
                            {WaitUntil fun {$} @C > N end}
                            {Terminate T}
                         end
                         keys: ['thread' suspend resume])
             suspendNotCounted(proc {$}
                                  C={NewCell 0}
                                  T={StartLoop C}
                                  N
                               in
                                  {Thread.suspend T}
                                  {Thread.suspend T}
                                  {Thread.isSuspended T} = true
                                  N=@C
                                  {Delay 100}
                                  @C = N
                                  %% One resume undoes any number of suspends
                                  {Thread.resume T}
                                  {Thread.isSuspended T} = false
                                  {WaitUntil fun {$} @C > N end}
                                  %% Resuming a thread that is not suspended
                                  %% does nothing
                                  {Thread.resume T}
                                  {Thread.isSuspended T} = false
                                  {Terminate T}
                               end
                               keys: ['thread' suspend resume])
             suspendBlocked(proc {$}
                               X Done T
                            in
                               thread T={Thread.this} {Wait X} Done=unit end
                               {WaitUntil fun {$} {Thread.state T} == blocked end}
                               {Thread.suspend T}
                               {Thread.isSuspended T} = true
                               {Thread.state T} = blocked
                               %% Binding X makes T runnable, but it stays
                               %% suspended
                               X=unit
                               {Thread.state T} = runnable
                               {Delay 200}
                               {IsDet Done} = false
                               {Thread.isSuspended T} = true
                               {Thread.resume T}
                               {Wait Done}
                               {WaitUntil fun {$} {Thread.state T} == terminated end}
                            end
                            keys: ['thread' suspend resume])
             suspendThenBlock(proc {$}
                                 %% Resumed while still blocked: T waits for
                                 %% X as usual
                                 X Done T
                              in
                                 thread T={Thread.this} {Wait X} Done=unit end
                                 {WaitUntil fun {$} {Thread.state T} == blocked end}
                                 {Thread.suspend T}
                                 {Thread.resume T}
                                 {Thread.state T} = blocked
                                 {Delay 100}
                                 {IsDet Done} = false
                                 X=unit
                                 {Wait Done}
                              end
                              keys: ['thread' suspend resume])
             suspendSelf(proc {$}
                            Started Done T
                         in
                            thread
                               T={Thread.this}
                               Started=unit
                               {Thread.suspend T}
                               %% Not reached before resumption: the suspension
                               %% is immediate
                               Done=unit
                            end
                            {Wait Started}
                            {WaitUntil fun {$} {Thread.isSuspended T} end}
                            {Delay 100}
                            {IsDet Done} = false
                            {Thread.resume T}
                            {Wait Done}
                         end
                         keys: ['thread' suspend resume])
             suspendTerminate(proc {$}
                                 %% As in Mozart 1, an exception injected in a
                                 %% suspended thread resumes it, so that it
                                 %% can handle it (and Thread.terminate works)
                                 C={NewCell 0}
                                 T={StartLoop C}
                              in
                                 {Thread.suspend T}
                                 {Thread.isSuspended T} = true
                                 {Terminate T}
                                 {Thread.isSuspended T} = false
                                 %% Suspending a terminated thread does nothing
                                 {Thread.suspend T}
                                 {Thread.isSuspended T} = false
                                 {Thread.state T} = terminated
                              end
                              keys: ['thread' suspend terminate])
             suspendInject(proc {$}
                              X Caught T
                           in
                              thread
                                 T={Thread.this}
                                 try {Wait X} catch E then Caught=E end
                              end
                              {WaitUntil fun {$} {Thread.state T} == blocked end}
                              {Thread.suspend T}
                              {Thread.injectException T hello}
                              {Thread.isSuspended T} = false
                              {Wait Caught}
                              Caught = hello
                           end
                           keys: ['thread' suspend injectException])
             termLock1(proc {$}
                          ID L={NewLock}
                          S A
                       in
                          thread
                             lock L then S=unit {Wait A} end
                          end
                          thread
                             ID={Thread.this}
                             lock L then skip end
                          end
                          {Wait ID}
                          %% Kill thread
                          {Thread.terminate ID}
                          A=1
                          lock L then skip end
                       end
                      keys: ['thread' 'lock' 'injectExcpetion' 'raise'])
             termLock2(proc {$}
                          %% As reported in bug 595
                          L={NewLock} DeathAgony=100 T1 T2
                          proc {TryLock N}
                             try
                                lock L then {Delay 1000} end
                             catch abortLock then
                                {Delay DeathAgony}
                             end
                          end
                       in
                          thread T1={Thread.this} {TryLock 1} end
                          {Delay 100}
                          thread T2={Thread.this} {TryLock 2} end
                          {Delay 100}
                          {Thread.injectException T2 abortLock}
                       end
                       keys: ['thread' 'lock' efixedBug])
            ])
end
