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
   Open
export
   Return
define
   N = 20

   Return =
   socketPort([
      %% A server socket bound without a port gets one from the operating
      %% system: many servers get distinct ports, and each port reaches its
      %% own server.  (Ports used to be drawn among 100, and taken only at
      %% listen time, so that servers could collide.)
      osAssignedPorts(
         proc {$}
            Servers = {Map {List.number 1 N 1}
                       fun {$ _} {New Open.socket init} end}
            Ports = {Map Servers fun {$ S} {S bind(port:$)} end}
         in
            {ForAll Ports proc {$ P} true = P > 0 andthen P < 65536 end}
            {Length {Dedup {Sort Ports Value.'<'}}} = N
            {ForAll {List.zip Servers Ports fun {$ S P} S#P end}
             proc {$ S#P}
                Expected = {Int.toString P}
                Client
             in
                {S listen}
                thread
                   {S accept}
                   {S write(vs:Expected)}
                end
                Client = {New Open.socket client(host:'127.0.0.1' port:P)}
                {ReadN Client {Length Expected}} = Expected
                %% Only the client closes: reading to the end of the stream,
                %% and closing after the peer, are tested elsewhere.
                {Client close}
             end}
         end
         keys:[open socket tcp port])
   ])

   %% Reads exactly N bytes from the socket S.
   fun {ReadN S N}
      if N == 0 then nil
      else
         Got = {S read(list:$ size:N)}
      in
         if Got == nil then raise unexpectedEndOfStream(N) end end
         {Append Got {ReadN S N-{Length Got}}}
      end
   end

   fun {Dedup Xs}
      case Xs
      of X|Y|Zs andthen X == Y then {Dedup Y|Zs}
      [] X|Ys then X|{Dedup Ys}
      [] nil then nil
      end
   end
end
