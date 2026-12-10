%% Copyright © 2011, Université catholique de Louvain
%% All rights reserved.
%%
%% Redistribution and use in source and binary forms, with or without
%% modification, are permitted provided that the following conditions are met:
%%
%% *  Redistributions of source code must retain the above copyright notice,
%%    this list of conditions and the following disclaimer.
%% *  Redistributions in binary form must reproduce the above copyright notice,
%%    this list of conditions and the following disclaimer in the documentation
%%    and/or other materials provided with the distribution.
%%
%% THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
%% AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
%% IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
%% ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
%% LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
%% CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
%% SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
%% INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
%% CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
%% ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
%% POSSIBILITY OF SUCH DAMAGE.

%%
%% Authors:
%%   Sébastien Doeraene <sjrdoeraene@gmail.com>
%%   Benoit Daloze
%%

functor

require
   BootPickle at 'x-oz://boot/Pickle'
   BootOS at 'x-oz://boot/OS'

export
   Save
   SaveCompressed
   SaveWithHeader
   SaveWithCells

   Load
   LoadWithHeader

   Pack
   PackWithCells
   PackWithReplacements
   Unpack

define

   %% A file saved with a header is laid out as
   %%   Header (UTF-8 text)  HeaderMagic (4 bytes)  Pickle
   %% A file without header is a plain pickle, as written by Save.
   %%
   %% A plain pickle starts with its node count as a 4-byte big-endian
   %% integer, so its first byte is 0 unless it has more than 2^24 nodes,
   %% whereas a header is text and never starts with a 0 byte.  Loading a
   %% plain pickle therefore only costs the reading of one byte more.
   HeaderMagic = [0x56 0xb4 0x8c 0x48]

   %% Headers longer than this are not searched for.
   MaxHeader = 1024 * 1024
   ChunkSize = 4096

   %% Only plain file names are inspected, not URLs with a scheme.  A single
   %% letter before the colon is a Windows drive: C:\dir\file or C:/dir/file.
   fun {IsLocalFile URL}
      S = {VirtualString.toString URL}
   in
      {List.member &: S} == false orelse
      (case S of _|&:|_ then true else false end)
   end

   %% Returns the open file F, or none.
   fun {TryOpen URL}
      if {IsLocalFile URL} then
         try {BootOS.fopen URL "rb"} catch _ then none end
      else none
      end
   end

   %% Reads at most N bytes of F, as a list.
   fun {ReadBytes F N}
      Tail Bytes
   in
      {BootOS.fread F N Tail _ Bytes}
      Tail = nil
      Bytes
   end

   %% Returns Head followed by the rest of F, as a list of bytes.
   fun {ReadRest F Head}
      fun {Loop Acc}
         case {ReadBytes F 65536} of nil then Acc
         [] Bs then {Loop {Append {List.reverse Bs} Acc}}
         end
      end
   in
      {Append Head {List.reverse {Loop nil}}}
   end

   %% Opens URL if it is a local file with a header, otherwise returns none.
   %% Returns HeaderBytes#PickleBytes (lists of bytes) and closes the file.
   %% Files without header are detected from their first byte (see above).
   fun {ReadHeader URL}
      case {TryOpen URL} of none then none
      [] F then
         fun {Scan Bytes K Acc N}
            case Bytes
            of nil then
               case {ReadBytes F ChunkSize}
               of nil then none
               [] More then
                  if N > MaxHeader then none else {Scan More K Acc N} end
               end
            [] B|Rest then
               K1 = if B == {List.nth HeaderMagic K+1} then K+1
                    elseif B == 0x56 then 1
                    else 0
                    end
            in
               if K1 == 4 then
                  {List.reverse {List.drop Acc 3}}#{ReadRest F Rest}
               else
                  {Scan Rest K1 B|Acc N+1}
               end
            end
         end
         First = {ReadBytes F ChunkSize}
         Res = case First of 0|_ then none
               [] nil then none
               else {Scan First 0 nil 0}
               end
      in
         {BootOS.fclose F}
         Res
      end
   end

   %%
   %% Save and its variants
   %%

   fun {Save URL}
      {BootPickle.save URL nil}
   end

   proc {SaveCompressed Value FileName Level}
      {Save Value FileName}
   end

   proc {SaveWithHeader Value FileName Header Level}
      if {VirtualString.length Header} == 0 then
         %% No header: write a plain pickle, which the emulator itself can
         %% load (the compiler saves its .ozf files this way).
         {Save Value FileName}
      else
         %% Pickle first, so that a value that cannot be pickled does not
         %% truncate an existing file.
         Packed = {BootPickle.pack Value nil}
         F = {BootOS.fopen FileName "wb"}
      in
         {BootOS.fwrite F {Coders.encode Header [utf8]} _}
         {BootOS.fwrite F HeaderMagic _}
         {BootOS.fwrite F Packed _}
         {BootOS.fclose F}
      end
   end

   proc {SaveWithCells Value FileName Header Level}
      {SaveWithHeader Value FileName Header Level}
   end

   %%
   %% Load and its variants
   %%

   %% Pickle.load also reads files saved with a header, ignoring the header.
   fun {Load URL}
      case {ReadHeader URL} of none then {BootPickle.load URL}
      [] _#PickleBytes then {BootPickle.unpack {ByteString.make PickleBytes}}
      end
   end

   fun {LoadWithHeader URL}
      case {ReadHeader URL} of none then nil#{BootPickle.load URL}
      [] HeaderBytes#PickleBytes then
         {Coders.decode {ByteString.make HeaderBytes} [utf8]}#
         {BootPickle.unpack {ByteString.make PickleBytes}}
      end
   end

   %%
   %% Pack and its variants
   %%

   %%% {Pack Object} = BS
   %%%
   %%% Serialize an object into a ByteString. May throw an exception if the
   %%% object contains non-serializable components (e.g. cells, unbound variables)
   fun {Pack Value}
      {BootPickle.pack Value nil}
   end

   %%% {PackWithReplacements Object [From1#To1 From2#To2 ...]} = BS
   %%%
   %%% Serialize an object into a ByteString with some components temporarily
   %%% replaced. If the object contains any of FromN, they will all be replaced
   %%% by ToN before the serialization starts. Deserializing the byte string
   %%% will only give back ToN, not FromN. The Object itself will stay the same
   %%% after calling PackWithReplacements.
   PackWithReplacements = BootPickle.pack

   fun {PackWithCells Value}
      {Pack Value}
   end

   %%
   %% Unpack and its variants
   %%

   Unpack = BootPickle.unpack

end
