functor

import
   Property
   Open
   Space

export
   Return

define

   local
      fun {Deref S}
         case S of suspended(S) then {Deref S} else S end
      end
   in
      fun {AskVerbose S}
         {Deref {Space.askVerbose S}}
      end
   end

   % tests may be performed (1) either at top-level or in a space
   % and (2) either width debugging on or off.
   local
      proc {DebugGet B} {Property.get 'errors.debug' B} end
      proc {DebugSet B} {Property.put 'errors.debug' B} end
      LOCK = {NewLock}
      % perform the test in the appropriate context
      fun {Test Fun Debug TopLevel}
         D = {DebugGet}
      in
         lock LOCK then
            try
               {DebugSet Debug}
               if TopLevel then {Fun Debug true}
               elsecase {AskVerbose
                         {Space.new fun {$} {Fun Debug false} end}}
               of succeeded(entailed) then true else false end
            finally
               {DebugSet D}
            end
         end
      end
   in
      % L is a list of pairs of booleans DEBUG#TOPLEVEL, each
      % describing a context in which the test is to be performed
      % TEST returns true iff the test succeeds in all the
      % given contexts
      fun {TEST F L}
         case L of nil then true
         elseof (D#T)|L then
            {Test F D T} andthen {TEST F L}
         end
      end
   end
   % the various lists of contexts used in this test suite
   `?debug ?toplevel` = [true#true false#true false#true false#false]
   `-debug +toplevel` = [false#true]
   `+debug ?toplevel` = [true#true true#false]
   `-debug ?toplevel` = [false#true false#false]

   % NOTATION: each test is preceded by a comment that indicates
   % in what contexts the test should be performed. ?debug means
   % that both debug on and debug off should be tried. +debug
   % means only debug on. -debug means only debug off.

   % TELL       failure 2=3     (?debug ?toplevel)
   fun {TELL Debug Toplevel}
      proc {Fail X} 2=X end
   in
      try {Fail 3} false
      catch E then
         if Debug then
            case E of failure(debug:d(info:_ stack:_))
            then true else false end
         else
            case E of failure(debug:unit)
            then true else false end
         end
      end
   end

   % DOT1       a(1).b==unit    (?debug ?toplevel)
   fun {DOT1 Debug TopLevel}
      try {Id a(1)}.b==unit catch F then
         case F of error(_ debug:d(info:_ stack:_))
         then true else false end
      end
   end
   fun {Id X} X end

   % OPEN       system Open non existent file   (?debug ?toplevel)
   fun {OPEN Debug TopLevel}
      try {New Open.file init(name:"NoSuchFile") _} false
      catch F then
         if TopLevel then
            if Debug then
               case F of system(_ debug:d(info:_ stack:_))
               then true else false end
            else
               case F of system(_ debug:unit)
               then true else false end
            end
         else
            case F of error(kernel(globalState io)
                            debug:d(info:_ stack:_))
            then true else false end
         end
      end
   end

   % LOCK       raising exception out LOCK/END  (-debug +toplevel)
   fun {LOCK Debug TopLevel}
      S={Space.new
         proc {$ Root}
            Zlock={NewLock}
            T1 T2 T3 Synch
         in
            Root=(T3#Synch)
            thread
               try
                  lock Zlock then
                     T1=a {Wait Synch} raise t end
                  end
               catch t then skip end
            end
            thread T2=b lock Zlock then T3=c end end
         end}
   in
      case (thread {AskVerbose S} end)
      of succeeded(stuck) then
         {Space.inject S
          proc {$ _#Synch} Synch=unit end}
         case (thread {AskVerbose S} end)
         of succeeded(entailed) then
            case {Space.merge S} of
               c#unit then true
            else false end
         else false end
      else false end
   end

   % DOT2:      type error for '.'      (+debug ?toplevel)
   fun {DOT2 Debug TopLevel}
      try a.{Id a(b)}
      catch F then
         case F of error(kernel(type _ _ _ _ _) debug:_)
         then true end
      end
   end

   % Finally:   finally         (-debug ?toplevel)
   fun {FINALLY Debug TopLevel}
      fun {Boom} raise t end end
      proc {Set X} X=a end
      X
   in
      try
         try {Boom} finally {Set X} end
      catch t then
         {IsDet X} andthen X==a
      end
   end

   % errors.debug: the default is true, the stack is a non-empty list, and
   % the property is restored after being switched off.
   fun {DEBUGDEFAULT}
      Old = {Property.get 'errors.debug'}
      fun {HasStack S} case S of _|_ then true else false end end
      fun {T1}
         try _={Id a(1)}.b false
         catch error(_ debug:d(info:_ stack:S)) then {HasStack S} end
      end
      fun {T2}
         try {New Open.file init(name:"NoSuchFile") _} false
         catch system(_ debug:d(info:_ stack:S)) then {HasStack S} end
      end
      proc {Fail23 X} 2=X end
      fun {T3}
         try {Fail23 3} false
         catch failure(debug:d(info:_ stack:S)) then {HasStack S} end
      end
      R
   in
      try
         {Property.put 'errors.debug' true}
         R = (Old == true) andthen {T1} andthen {T2} andthen {T3}
      finally
         {Property.put 'errors.debug' Old}
      end
      R
   end

   % with errors.debug=false failure and system exceptions get debug:unit,
   % error exceptions keep their stack, and the property is restored.
   fun {DEBUGOFF}
      Old = {Property.get 'errors.debug'}
      R
   in
      try
         {Property.put 'errors.debug' false}
         R = try {New Open.file init(name:"NoSuchFile") _} false
             catch system(_ debug:unit) then true end
      finally
         {Property.put 'errors.debug' Old}
      end
      R andthen {Property.get 'errors.debug'} == Old
   end

   % A failed tell in a space raises a failure exception that the thread can
   % catch; only an uncaught failure fails the space (as in Mozart 1).
   fun {SPACECATCH}
      S = {Space.new proc {$ R}
                        R = try 2={Id 3} no
                            catch failure(debug:_) then yes
                            end
                     end}
   in
      {AskVerbose S} == succeeded(entailed) andthen {Space.merge S} == yes
   end

   % The same in a thread created inside the space.
   fun {SPACETHREADCATCH}
      S = {Space.new proc {$ R}
                        thread
                           R = try {Id a}=b no
                               catch failure(...) then caught
                               end
                        end
                     end}
   in
      {AskVerbose S} == succeeded(entailed) andthen {Space.merge S} == caught
   end

   % Uncaught failures fail the space: without any handler, with a handler
   % for other exceptions only, after a finally, in a thread of the space,
   % and for a failure exception raised explicitly.
   fun {SPACEUNCAUGHT}
      fun {Fails P}
         {AskVerbose {Space.new P}} == failed
      end
   in
      {Fails proc {$ _} 2={Id 3} end}
      andthen {Fails proc {$ _}
                        try 2={Id 3} catch error(...) then skip end
                     end}
      andthen {Fails proc {$ R}
                        try 2={Id 3} finally R=done end
                     end}
      andthen {Fails proc {$ _}
                        thread try {Id a}=b catch system(...) then skip end end
                     end}
      andthen {Fails proc {$ _} raise failure(debug:unit) end end}
      andthen {Fails proc {$ _} raise failure end end}
   end

   XFails = xfails

   Return=except({Map
           [
            tell(     fun{$}{TEST TELL    `?debug ?toplevel`}end)
            dot1(     fun{$}{TEST DOT1    `?debug ?toplevel`}end)
            open(     fun{$}{TEST OPEN    `?debug ?toplevel`}end)
            debugDefault(fun{$}{DEBUGDEFAULT}end)
            debugOff(fun{$}{DEBUGOFF}end)
            spaceCatch(fun{$}{SPACECATCH}end)
            spaceThreadCatch(fun{$}{SPACETHREADCATCH}end)
            spaceUncaught(fun{$}{SPACEUNCAUGHT}end)
            'lock'(   fun{$}{TEST LOCK    `-debug +toplevel`}end)
            dot2(     fun{$}{TEST DOT2    `+debug ?toplevel`}end)
            'finally'(fun{$}{TEST FINALLY `-debug ?toplevel`}end)
           ]
           fun {$ T}
              L={Label T}
              Base = L(equal(T.1 true) keys:[except])
           in
              case {CondSelect XFails L unit} of unit then Base
              [] R then {AdjoinAt Base xfail R}
              end
           end}
         )
end
