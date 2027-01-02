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

%% Behaviours of the Mozart 1.4 documentation that Mozart2 does not
%% implement yet, although the procedures exist.  Each test is an expected
%% failure (xfail): it must pass once the behaviour is implemented, and the
%% xfail must then be removed.  See platform-test/doc/README.md.

functor
import
   Application
   Open
   OS
   Pickle
   Property
export
   Return
define
   IsWindows = {Property.get 'platform.os'} == win32

   %% Fail unless Proc raises an exception.  (Not "true = {Raises Proc}":
   %% the result of a function is bound inside its try, which would catch
   %% the failure of the unification.)
   proc {ExpectRaise Proc}
      Raised = try {Proc} false catch _ then true end
   in
      if {Not Raised} then raise expectedAnException end end
   end

   %% True if the exception X has a record labelled L, at any depth
   fun {Mentions X L D}
      D > 0 andthen {IsRecord X} andthen
      ({Label X} == L orelse
       {Some {Record.toList X} fun {$ Y} {Mentions Y L D-1} end})
   end

   %% A port that no server listens to, and a pid that no process has
   NoSuchPid = 2147483000

   %% OS.wait does not block (as in Mozart 1): it returns pid 0 while no
   %% child has changed state.  Poll until it returns Pid (ignoring other
   %% children, which it reaps), and return the raw status.
   fun {WaitFor Pid}
      fun {Loop N}
         if N == 0 then raise waitTimeout(Pid) end end
         W S in
         {OS.wait W S}
         if W == Pid then S
         else
            if W == 0 then {Delay 10} end
            {Loop N-1}
         end
      end
   in
      {Loop 500}
   end

   %% These tests need a POSIX shell.  Leave them out on Windows: if they did
   %% nothing there, they would count as unexpected successes.
   PosixOnly = [openFileMode osWait]

   Return = thread  % waits for Tests, below
               {AdjoinAt Tests 1
                {Filter Tests.1
                 fun {$ Test}
                    {Not IsWindows andthen {Member {Label Test} PosixOnly}}
                 end}}
            end

   Tests =
   knownStubs([
      openFileExclude(
         proc {$}
            Name = {OS.tmpnam}
            F = {New Open.file init(name:Name flags:[write create truncate])}
         in
            {F close}
            %% exclude: create the file, fail if it exists
            {{New Open.file init(name:Name#'x' flags:[write create exclude])}
             close}
            {ExpectRaise
                    proc {$}
                       G = {New Open.file init(name:Name
                                               flags:[write create exclude])}
                    in
                       {G close}
                    end}
         end
         keys:[open file]
         xfail:'Open.file ignores the flag exclude')

      openFileMode(
         proc {$}
            if {Not IsWindows} then
               Name = {OS.tmpnam}
               F = {New Open.file init(name:Name flags:[write create]
                                       mode:mode(owner:[read]))}
            in
               {F close}
               %% The file must be readable but not writable
               0 = {OS.system 'test -r '#Name#' && test ! -w '#Name}
            end
         end
         keys:[open file]
         xfail:'Open.file ignores the mode of a created file')

      pickleHeader(
         proc {$}
            Name = {OS.tmpnam}
            Header Value
         in
            {Pickle.saveWithHeader foo(bar) Name "my header" 0}
            Header#Value = {Pickle.loadWithHeader Name}
            Value = foo(bar)
            "my header" = {VirtualString.toString Header}
         end
         keys:[pickle]
         xfail:'Pickle.saveWithHeader does not write the header')

      osKill(
         proc {$}
            %% Like Mozart 1, OS.kill returns the result of kill(2): -1 for a
            %% missing process (it does not raise).  On Windows OpenProcess
            %% fails the same way.
            {OS.kill NoSuchPid 'SIGTERM' ~1}
            %% An unknown signal name is a type error.
            {ExpectRaise proc {$} {OS.kill NoSuchPid 'SIGNOSUCH' _} end}
         end
         keys:[os process])

      osWait(
         proc {$}
            if {Not IsWindows} then
               Pid = {OS.exec 'true' nil false}
               Status = {WaitFor Pid}
            in
               %% Raw waitpid status: exited with code 0
               Status = 0
            end
         end
         keys:[os process])

      osKillWait(
         proc {$}
            if {Not IsWindows} then
               Pid = {OS.exec 'sleep' ["30"] false}
               Status
            in
               {OS.kill Pid 'SIGTERM' 0}
               Status = {WaitFor Pid}
               %% WIFSIGNALED / WTERMSIG: the low 7 bits of the raw status
               %% are the signal number (15 = SIGTERM).
               Status mod 128 = 15
            end
         end
         keys:[os process])

      bindAnyPort(
         %% bind(0) must let the system choose a free port, even when the
         %% ports 1234 to 1333, which Mozart2 used to pick from, are taken.
         proc {$}
            Taken = for P in 1234..1333 collect:C do
                       try
                          S = {OS.socket 'PF_INET' 'SOCK_STREAM' ""}
                       in
                          {OS.bind S P}
                          {OS.listen S 1}
                          {C S}
                       catch _ then skip
                       end
                    end
            S = {OS.socket 'PF_INET' 'SOCK_STREAM' ""}
         in
            try
               {OS.bind S 0}
               {OS.listen S 1}
               {OS.close S}
            finally
               for T in Taken do {OS.close T} end
            end
         end
         keys:[os socket])

      acceptHostPort(
         proc {$}
            S = {OS.socket 'PF_INET' 'SOCK_STREAM' ""}
            Port Host ClientPort Conn
         in
            {OS.bind S 0}
            {OS.listen S 1}
            Port = {OS.getSockName S}
            thread
               C = {OS.socket 'PF_INET' 'SOCK_STREAM' ""}
            in
               {OS.connect C localhost Port}
            end
            {OS.accept S Host ClientPort Conn}
            {OS.close Conn}
            {OS.close S}
            true = {IsDet Host}
            true = {IsDet ClientPort}
         end
         keys:[os socket])

      acceptHostPortValues(
         proc {$}
            S = {OS.socket 'PF_INET' 'SOCK_STREAM' ""}
            Port Host ClientPort Conn
         in
            {OS.bind S 0}
            {OS.listen S 1}
            Port = {OS.getSockName S}
            true = Port > 0
            thread
               C = {OS.socket 'PF_INET' 'SOCK_STREAM' ""}
            in
               {OS.connect C '127.0.0.1' Port}
            end
            {OS.accept S Host ClientPort Conn}
            {OS.close Conn}
            {OS.close S}
            "127.0.0.1" = {VirtualString.toString Host}
            true = {IsInt ClientPort}
            true = ClientPort > 0
            true = ClientPort \= Port
         end
         keys:[os socket])

      udpSocket(
         proc {$}
            S = {OS.socket 'PF_INET' 'SOCK_DGRAM' ""}
            Port Got
         in
            {OS.bind S 0}
            Port = {OS.getSockName S}
            _ = {OS.sendTo S "ping" nil localhost Port}
            {OS.receiveFrom S 100 nil Got nil _ _ _}
            "ping" = Got
            {OS.close S}
         end
         keys:[os socket udp]
         xfail:'datagram sockets are not implemented')

      getGuiArgs(
         %% Without a graphical option sheet, it must say so, not block
         proc {$}
            try
               _ = {Application.getGuiArgs record}
            catch E then
               true = {Mentions E notSupported 6}
            end
         end
         keys:[application]
         timeout:5000
         xfail:'Application.getGuiArgs does not raise notSupported')
   ])
end
