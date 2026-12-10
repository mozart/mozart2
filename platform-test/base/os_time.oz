%%%
%%% Authors:
%%%   Guillaume Maudoux
%%%
%%% Copyright:
%%%   Guillaume Maudoux, 2026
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
   OS
export
   Return
define
   proc {Check B}
      if B then skip else raise testFailed end end
   end

   Features = [hour isDst mDay min mon sec wDay yDay year]
   Ranges = r(sec:0#61 min:0#59 hour:0#23 mDay:1#31 mon:0#11
              wDay:0#6 yDay:0#365 isDst:0#1)

   proc {CheckRecord R}
      {Record.arity R} = Features
      for F in Features do
         {IsInt R.F} = true
         if {HasFeature Ranges F} then
            case Ranges.F of Lo#Hi then
               {Check (R.F >= Lo andthen R.F =< Hi)}
            end
         end
      end
   end

   %% Seconds since the start of the day (UTC), from a time record.
   fun {DaySeconds R} R.hour*3600 + R.min*60 + R.sec end

   Return =
   os_time([
      time(
         proc {$}
            T1 = {OS.time}
            T2 = {OS.time}
         in
            {IsInt T1} = true
            {Check (T1 > 1700000000)}
            {Check (T2 >= T1)}
         end
         keys:[os time])

      gmTime(
         proc {$}
            {CheckRecord {OS.gmTime}}
         end
         keys:[os time])

      localTime(
         proc {$}
            {CheckRecord {OS.localTime}}
         end
         keys:[os time])

      gmTimeAgreesWithTime(
         proc {$}
            T1 = {OS.time}
            G = {OS.gmTime}
            T2 = {OS.time}
            %% Time of day, modulo a day, between the two readings of OS.time
            D = ({DaySeconds G} - (T1 mod 86400) + 86400) mod 86400
         in
            {Check (D =< T2 - T1)}
            %% The year is consistent with the epoch time (2023..2200)
            {Check (G.year >= 123 andthen G.year < 300)}
         end
         keys:[os time])

      localTimeAgreesWithGmTime(
         proc {$}
            L = {OS.localTime}
            G = {OS.gmTime}
            %% The offset is a multiple of 15 minutes, at most 14 hours
            D = {DaySeconds L} - {DaySeconds G}
            Off = ((D + 86400 + 43200) mod 86400) - 43200
         in
            {Check (Off mod 900 =< 2 orelse Off mod 900 >= 898)}
            {Check (Off =< 14*3600 andthen Off >= ~12*3600)}
         end
         keys:[os time])
   ])
end
