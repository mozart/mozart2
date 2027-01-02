%%%
%%% Authors:
%%%   Arthur Louette (UCLouvain)
%%%
%%% Copyright:
%%%   Arthur Louette, 2026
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
   Return =
   os_servbyname([
      %% An unknown service gives false.
      unknown(
         proc {$}
            {OS.getServByName "no-such-service-xyz" "tcp"} = false
            {OS.getServByName 'no-such-service-xyz' 'udp'} = false
         end
         keys:[os servbyname])

      %% Known services give their port, unless the machine has no services
      %% database (a minimal container): then both are unknown.
      knownServices(
         proc {$}
            Http = {OS.getServByName "http" "tcp"}
            Ssh = {OS.getServByName "ssh" "tcp"}
         in
            if Http == false andthen Ssh == false then skip
            else
               Http = 80
               Ssh = 22
            end
         end
         keys:[os servbyname])

      %% The result is an integer or false, whatever the kind of virtual
      %% string given.
      resultType(
         proc {$}
            for N#P in ["http"#"tcp" 'http'#'tcp' "http"#'tcp' 'http'#"tcp"
                        "no-such-service-xyz"#"tcp"] do
               R = {OS.getServByName N P}
            in
               if R \= false then {IsInt R} = true end
            end
            %% Atoms and strings are interchangeable.
            {OS.getServByName "http" "tcp"} = {OS.getServByName 'http' 'tcp'}
         end
         keys:[os servbyname])
   ])
end
