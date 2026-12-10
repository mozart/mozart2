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

      %% A created file gets the default mode owner:[write] all:[read]
      %% (before the umask), so the owner can read and write it.
      fileDefaultMode(
         proc {$}
            Name = {OS.tmpnam}
            F = {New Open.file init(name:Name flags:[write create])}
         in
            {F write(vs:"x")}
            {F close}
            if {Property.get 'platform.os'} \= win32 then
               0 = {OS.system 'test -r '#Name#' && test -w '#Name}
            end
            _ = {OS.system 'rm -f '#Name}
         end
         keys:[open file])

      %% tell gives the position of the seek pointer after writes, reads
      %% and seeks; seek and the following reads and writes agree with it.
      fileSeekTell(
         proc {$}
            Name = {OS.tmpnam}
            F = {New Open.file init(name:Name flags:[read write create])}
         in
            {F tell(offset:$)} = 0
            {F write(vs:"Hello")}
            {F tell(offset:$)} = 5
            {F write(vs:", world")}
            {F tell(offset:$)} = 12
            {F seek(whence:set offset:7)}
            {F tell(offset:$)} = 7
            {F read(list:$ size:3)} = "wor"
            {F tell(offset:$)} = 10
            {F seek(whence:current offset:~4)}
            {F tell(offset:$)} = 6
            {F write(vs:"W")}
            {F tell(offset:$)} = 7
            {F seek(whence:'end' offset:~2)}
            {F tell(offset:$)} = 10
            {F read(list:$ size:all)} = "ld"
            {F seek}
            {F tell(offset:$)} = 0
            {F read(list:$ size:all)} = "Hello,Wworld"
            {F tell(offset:$)} = 12
            {F close}
            _ = {OS.system 'rm -f '#Name}
         end
         keys:[open file seek tell])

      %% Data written with write is in the file as soon as write returns,
      %% before close: another file object and another process read it.
      fileWriteNotBuffered(
         proc {$}
            Name = {OS.tmpnam}
            Out = {New Open.file init(name:Name flags:[write create truncate])}
            fun {ReadBack}
               In = {New Open.file init(name:Name flags:[read])}
               Data = {In read(list:$ size:all)}
            in
               {In close}
               Data
            end
         in
            {Out write(vs:"Hello")}
            {ReadBack} = "Hello"
            {Out write(vs:", world")}
            {ReadBack} = "Hello, world"
            if {Property.get 'platform.os'} \= win32 then
               0 = {OS.system 'test "$(cat '#Name#')" = "Hello, world"'}
            end
            {Out close}
            _ = {OS.system 'rm -f '#Name}
         end
         keys:[open file write])
   ])
end
