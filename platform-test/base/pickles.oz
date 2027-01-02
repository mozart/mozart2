%%%
%%% Authors:
%%%   Ralf Scheidhauer <scheidhr@dfki.de>
%%%
%%% Copyright:
%%%   Ralf Scheidhauer, 1998
%%%
%%% Last change:
%%%   $Date$ by $Author$
%%%   $Revision$
%%%
%%% This file is part of Mozart, an implementation of Oz 3:
%%%   http://www.mozart-oz.org
%%%
%%% See the file "LICENSE" or
%%%   http://www.mozart-oz.org/LICENSE.html
%%% for information on usage and redistribution
%%% of this file, and for a DISCLAIMER OF ALL
%%% WARRANTIES.
%%%

functor
import
   Pickle(save load saveCompressed pack unpack)
   OS
   Module
   %% FS(value)   % FS (and FD) are unsupported: see the fsAndFd test
export
   Return
define

   %% Cleanup only: OS.unlink is not implemented yet (known-gaps.txt, where
   %% its absence is tested), the temporary files are left behind.
   proc {Unlink File}
      if {HasFeature OS unlink} then {OS.unlink File} end
   end

   fun {TrySave Val File}
      try
         {Pickle.save Val File}
         nil
      catch error(dp(generic 'pickle:nogoods'
                     _ ('Resources'#X)|_) ...) then
         X
      []    error(dp(generic 'pickle:resources'
                     _ ('Resources'#X)|_) ...) then
         X
      end
   end

   fun {TryPack Val}
      try
         {Pickle.pack Val _} nil
      catch error(dp(generic 'pickle:nogoods'
                     _ ('Resources'#X)|_) ...) then
         X
      []    error(dp(generic 'pickle:resources'
                     _ ('Resources'#X)|_) ...) then
         X
      end
   end

   Nogoods =
     [{NewCell 1}
      {NewPort _}
      _
      %% _::0#1   % waits for FD (unsupported), see the fsAndFd test
      {New BaseObject noop}
     ]
   %% Sited entities are resources, like in Mozart 1.
   SitedNogoods =
     [proc sited {$} skip end
      class $ prop sited end
      Pickle.save
     ]

   NN = {NewName}
   Goods =
     [4711
      111111111111111111111111111111111111111111111111
      23.056
      f(a:    'an atom with blanks'
        2:    Append
        true: fun {$ X Y} X+Y end
        cycle: Goods)
      %% {ByteString.make "bla"}   % see the byteString test
      %% {FS.value.make [1 4 6]}   % waits for FS (unsupported)
     ]

   %% The original Goods also contain a chunk and the class BaseObject:
   %% Mozart2 does not preserve their identity through a pickle, they are in
   %% IdentityGoods (see fileNoIdentity and packNoIdentity).
   IdentityGoods =
     [{NewChunk IdentityGoods}
      f(NN: BaseObject)]

   %% The chunk and the class of IdentityGoods are copied by a pickle: not
   %% equal to the originals, but with the same contents.
   proc {CheckNoIdentity Loaded}
      Chunk = IdentityGoods.1
      Class = IdentityGoods.2.1.NN
      LChunk = Loaded.1
      LClass = Loaded.2.1.NN
   in
      if LChunk == Chunk then raise base(pickles(chunkIdentity)) end end
      if LClass == Class then raise base(pickles(classIdentity)) end end
      %% the chunk contains the list that contains it
      LChunk.1 = LChunk
      if {IsObject {New LClass noop}} then skip
      else raise base(pickles(classNotUsable)) end end
   end

   proc {FileRoundtrip Goods}
      Tmp = {OS.tmpnam}
   in
      {TrySave Goods Tmp} = nil
      if {Pickle.load Tmp} \= Goods then
         raise base(pickles('loaded goods mismatched:'#Goods)) end
      end
      {Unlink Tmp}
   end
   proc {PackRoundtrip Goods}
      {TryPack Goods} = nil
      if {Pickle.unpack {Pickle.pack Goods}} \= Goods then
         raise base(pickles('packed goods mismatched:'#Goods)) end
      end
   end

   Return =
   pickles([file(proc {$}
                    Tmp = {OS.tmpnam} LoadedGoods
                 in
                    %% check nogoods
                    {All Nogoods fun {$ X} {TrySave X Tmp}==[X] end}=true
                    %% check saving
                    {TrySave Goods Tmp} = nil
                    LoadedGoods = {Pickle.load Tmp}
                    %%
                    cond Goods = LoadedGoods
                    then skip
                    else
                       raise
                          base(pickles('loaded goods mismatched:'
                                       #Goods#LoadedGoods))
                       end
                    end

                    %% check compressed save
                    {Pickle.saveCompressed Goods Tmp 9}
                    {Pickle.load Tmp} = Goods

                    {Unlink Tmp}
                 end
                 keys:[pickle])
            pack(proc {$}
                    LoadedGoods
                    Tmp
                 in
                    %% check nogoods
                    {All Nogoods fun {$ X} {TryPack X}==[X] end}=true
                    %% check saving
                    {TryPack Goods} = nil
                    Tmp={Pickle.pack Goods}
                    LoadedGoods = {Pickle.unpack Tmp}
                    %%
                    cond Goods = LoadedGoods
                    then skip
                    else
                       raise
                          base(pickles('packed goods mismatched:'
                                       #Goods#LoadedGoods))
                       end
                    end
                 end
                 keys:[pickle])
            byteString(proc {$}
                          Tmp = {OS.tmpnam}
                          BS = {ByteString.make "bla"}
                       in
                          {TrySave BS Tmp} = nil
                          {Pickle.load Tmp} = BS
                          {TryPack BS} = nil
                          {Pickle.unpack {Pickle.pack BS}} = BS
                       end
                       keys:[pickle byteString])
            byteStringBinary(proc {$}
                                BS = {ByteString.make
                                      {List.number 0 255 1}}
                             in
                                {Pickle.unpack {Pickle.pack f(BS BS "")}}
                                = f(BS BS "")
                                {Pickle.unpack {Pickle.pack {ByteString.make nil}}}
                                = {ByteString.make nil}
                             end
                             keys:[pickle byteString])
            %% An unknown kind of value in a pickle is an error, not a crash
            unknownKind(proc {$}
                           BS = {ByteString.make
                                 [0 0 0 1  0 0 0 1  0 0 0 1  99]}
                        in
                           try {Pickle.unpack BS _} raise noError end
                           catch error(...) then skip end
                        end
                        keys:[pickle])
            %% Mozart 1 kept the identity of chunks and classes through a
            %% pickle: loading in the same process gave back the same chunk.
            %% Mozart 2 deliberately does not (see packNotEql in pickle.oz):
            %% the original tests are kept here, commented out, and
            %% fileNoIdentity and packNoIdentity assert what Mozart 2 does.
            %%
            %% fileIdentity(proc {$} {FileRoundtrip IdentityGoods} end
            %%              keys:[pickle])
            %% packIdentity(proc {$} {PackRoundtrip IdentityGoods} end
            %%              keys:[pickle])
            fileNoIdentity(proc {$}
                              Tmp = {OS.tmpnam}
                           in
                              {TrySave IdentityGoods Tmp} = nil
                              {CheckNoIdentity {Pickle.load Tmp}}
                              {Unlink Tmp}
                           end
                           keys:[pickle])
            packNoIdentity(proc {$}
                              {TryPack IdentityGoods} = nil
                              {CheckNoIdentity
                               {Pickle.unpack {Pickle.pack IdentityGoods}}}
                           end
                           keys:[pickle])
            sitedSave(proc {$}
                         Tmp = {OS.tmpnam}
                      in
                         {All SitedNogoods fun {$ X} {TrySave X Tmp}==[X] end}=true
                      end
                      keys:[pickle])
            sitedPack(proc {$}
                         {All SitedNogoods fun {$ X} {TryPack X}==[X] end}=true
                      end
                      keys:[pickle])
            %% The original Nogoods and Goods also contain a finite domain
            %% variable (_::0#1) and a finite set value ({FS.value.make
            %% [1 4 6]}), commented out above.  What Mozart2 does today:
            %% FS and FD cannot be linked.
            fsAndFd(proc {$}
                       for M in ['x-oz://system/FS.ozf' 'x-oz://system/FD.ozf'] do
                          try Ms in
                             Ms={Module.link [M] $}
                             {Wait Ms.1}
                             raise unexpected(noError(M)) end
                          catch system(module(notFound load U)) then
                             if U \= M then raise unexpected(U) end end
                          end
                       end
                    end
                    keys:[pickle notSupported])])
end
