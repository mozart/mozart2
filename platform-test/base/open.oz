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
   Open
   OS
   Property
export
   Return
define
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

   Return =
   open([
      %% A TCP round trip through the loopback interface, with a request
      %% larger than a single read.
      socket(
         proc {$}
            Request = {Map {List.number 0 99999 1} fun {$ I} I mod 256 end}
            Server = {New Open.socket init}
            Port = {Server bind(port:$)}
            Client
         in
            {Server listen}
            thread
               {Server accept}
               {Server write(vs:{Reverse {ReadN Server {Length Request}}})}
               {Server close}
            end
            Client = {New Open.socket client(host:'127.0.0.1' port:Port)}
            {Client write(vs:Request)}
            {Client read(list:$ size:all)} = {Reverse Request}
            {Client close}
         end
         keys:[open socket tcp])

      %% Datagram sockets, through the loopback interface only.  Both
      %% sockets are bound to a port the system chooses.
      udpSendReceiveFrom(
         proc {$}
            A = {OS.socket 'PF_INET' 'SOCK_DGRAM' ""}
            B = {OS.socket 'PF_INET' 'SOCK_DGRAM' ""}
            PortA PortB Msg Host Port Len
         in
            {OS.bind A 0}
            {OS.bind B 0}
            PortA = {OS.getSockName A}
            PortB = {OS.getSockName B}
            true = (PortA > 0)
            true = (PortB > 0)
            true = (PortA \= PortB)
            5 = {OS.sendTo B "hello" nil "127.0.0.1" PortA}
            %% The received bytes end with the tail
            {OS.receiveFrom A 100 nil Msg "!" Host Port Len}
            "hello!" = Msg
            "127.0.0.1" = {VirtualString.toString Host}
            PortB = Port
            5 = Len
            %% The reply goes back to the reported sender
            2 = {OS.sendTo A "ok" nil Host Port}
            {OS.receiveFrom B 100 nil $ nil _ _ _} = "ok"
            {OS.close A}
            {OS.close B}
         end
         keys:[os socket udp])

      udpBinaryAndEmptyDatagrams(
         proc {$}
            S = {OS.socket 'PF_INET' 'SOCK_DGRAM' ""}
            Bytes = {List.number 0 255 1}
            Port
         in
            {OS.bind S 0}
            Port = {OS.getSockName S}
            256 = {OS.sendTo S Bytes nil localhost Port}
            {OS.receiveFrom S 1000 nil $ nil _ _ 256} = Bytes
            %% An empty datagram is a message too
            0 = {OS.sendTo S "" nil localhost Port}
            {OS.receiveFrom S 1000 nil $ nil _ _ 0} = nil
            {OS.close S}
         end
         keys:[os socket udp])

      %% As recvfrom(2), and Mozart 1: a datagram longer than the size asked
      %% for is truncated, and the rest of it is lost.
      udpTruncate(
         proc {$}
            S = {OS.socket 'PF_INET' 'SOCK_DGRAM' ""}
            Port
         in
            {OS.bind S 0}
            Port = {OS.getSockName S}
            10 = {OS.sendTo S "0123456789" nil localhost Port}
            4 = {OS.sendTo S "next" nil localhost Port}
            {OS.receiveFrom S 4 nil $ nil _ _ 4} = "0123"
            {OS.receiveFrom S 100 nil $ nil _ _ 4} = "next"
            {OS.close S}
         end
         keys:[os socket udp])

      udpFlags(
         proc {$}
            S = {OS.socket 'PF_INET' 'SOCK_DGRAM' ""}
            Port
         in
            {OS.bind S 0}
            Port = {OS.getSockName S}
            4 = {OS.sendTo S "peek" ['MSG_DONTROUTE'] localhost Port}
            %% MSG_PEEK leaves the datagram in the queue
            {OS.receiveFrom S 100 ['MSG_PEEK'] $ nil _ _ 4} = "peek"
            {OS.receiveFrom S 100 nil $ nil _ _ 4} = "peek"
            %% Flags are checked
            try
               _ = {OS.sendTo S "x" ['MSG_PEEK'] localhost Port}
               raise noTypeError end
            catch error(kernel(type ...) ...) then skip
            end
            {OS.close S}
         end
         keys:[os socket udp])

      %% A pending receive suspends its thread only, not the VM
      udpReceiveSuspendsThread(
         proc {$}
            S = {OS.socket 'PF_INET' 'SOCK_DGRAM' ""}
            Port Got
         in
            {OS.bind S 0}
            Port = {OS.getSockName S}
            thread {OS.receiveFrom S 100 nil Got nil _ _ _} end
            {Delay 100}
            true = {IsFree Got}
            _ = {OS.sendTo S "late" nil localhost Port}
            {Wait Got}
            "late" = Got
            {OS.close S}
         end
         keys:[os socket udp 'thread'])

      %% Closing a socket ends the receive that waits on it with an
      %% exception, and the descriptor cannot be used any more
      udpClose(
         proc {$}
            S = {OS.socket 'PF_INET' 'SOCK_DGRAM' ""}
            Result
         in
            {OS.bind S 0}
            thread
               Result = try
                           {OS.receiveFrom S 100 nil _ nil _ _ _}
                           received
                        catch _ then raised
                        end
            end
            {Delay 100}
            {OS.close S}
            raised = Result
            try
               _ = {OS.sendTo S "x" nil localhost 9}
               raise noException end
            catch system(os(...) ...) then skip
            end
         end
         keys:[os socket udp])

      udpOpenSocket(
         proc {$}
            A = {New Open.socket init(type:datagram)}
            B = {New Open.socket init(type:datagram)}
            PortA = {A bind(port:$)}
            PortB = {B bind(port:$)}
            Host Port Len
         in
            %% host defaults to localhost
            {B send(vs:"hi there" port:PortA)}
            {A receive(list:$ host:Host port:Port len:Len)} = "hi there"
            "127.0.0.1" = {VirtualString.toString Host}
            PortB = Port
            8 = Len
            %% Without host and port, the sender is not asked for
            {A send(vs:"back" port:PortB host:'127.0.0.1' len:4)}
            {B receive(list:$ tail:"!" size:2 len:2)} = "ba!"
            {A close}
            {B close}
            try
               {A send(vs:"x" port:PortB)}
               raise noException end
            catch system(open(alreadyClosed ...) ...) then skip
            end
         end
         keys:[open socket udp])

      %% A file whose name is not ASCII.  The file stays in the current
      %% directory: the OS module cannot remove files.
      fileWithNonASCIIName(
         proc {$}
            Name = "open-test-été-Привет-🚀.txt"
            Content = "Hello from a file whose name is not ASCII"
            Out = {New Open.file init(name:Name flags:[write create truncate])}
            In
         in
            {Out write(vs:Content)}
            {Out close}
            In = {New Open.file init(name:Name flags:[read])}
            {In read(list:$ size:all)} = Content
            {In close}
            %% On Windows, OS.fopen does not use Unicode file names yet, so
            %% the name of the file is wrong (but it opens with the same
            %% name, as above).
            if {Property.get 'platform.os'} \= win32 then
               {Member Name {OS.getDir '.'}} = true
            end
         end
         keys:[open file unicode])
   ])
end
