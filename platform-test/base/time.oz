%%%
%%% The time.* properties
%%%

functor
import
   Property
   System
export
   Return
define
   proc {Burn Until}
      if {Property.get 'time.user'} < Until then
         _ = {List.number 1 10000 1}
         {Burn Until}
      end
   end

   Return =
   time([cpu(proc {$}
                T0 = {Property.get time}
                {Burn T0.user + 50}
                T1 = {Property.get time}
             in
                true = T1.user >= T0.user + 50
                true = T1.system >= T0.system
                true = T1.run > T0.run
                true = T1.run =< T1.user
             end
             keys:[property time])
         wallClock(proc {$}
                      T0 = {Property.get 'time.total'}
                      {Delay 100}
                      T1 = {Property.get 'time.total'}
                   in
                      %% Delay counts from the last time slice: it can be some
                      %% milliseconds shorter than asked
                      true = T1 - T0 >= 50
                      true = T1 - T0 < 60000
                   end
                   keys:[property time])
         gc(proc {$}
               T0 = {Property.get 'time.gc'}
               L = {List.number 1 300000 1}
               proc {GC}
                  if {Property.get 'time.gc'} == T0 then
                     {System.gcDo}
                     {GC}
                  end
               end
            in
               {GC}
               300000 = {Length L}
            end
            keys:[property time gc])])
end
