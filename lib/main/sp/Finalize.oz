%%%
%%% Authors:
%%%   Denys Duchier (duchier@ps.uni-sb.de)
%%%
%%% Contributor:
%%%   Christian Schulte, 1998
%%%
%%% Copyright:
%%%   Denys Duchier, 1997
%%%
%%% Last change:
%%%   $Date$ by $Author$
%%%   $Revision$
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

export
   register:   Register
   everyGC:    EveryGC
   guardian:   Guardian
   postmortem: Postmortem

define
   %% Mozart 2 has no System.postmortem builtin: it is built on a weak
   %% dictionary.  The key of an entry is a fresh name that maps (strongly)
   %% to the port and the value to send; the weakly held X triggers it.
   local
      PMTable
      PMPending = {NewDictionary}
   in
      proc {Postmortem X P Y}
         Key = {NewName}
      in
         {Dictionary.put PMPending Key P#Y}
         {WeakDictionary.put PMTable Key X}
      end
      thread
         {ForAll {NewWeakDictionary $ PMTable}
          proc {$ Key#_}
             PP#YY = {Dictionary.get PMPending Key}
          in
             {Dictionary.remove PMPending Key}
             {Send PP YY}
          end}
      end
   end

   proc {Guardian Finalizer ?Register}
      Table
      proc {FinalizeEntry _#Value}
         {Finalizer Value}
      end
   in
      thread {ForAll {NewWeakDictionary $ Table} FinalizeEntry} end
      proc {Register Value}
         {WeakDictionary.put Table {NewName} Value}
      end
   end

   local
      HandlerTable = {NewDictionary}
      ValueTable
   in
      proc {Register Value Handler}
         Key = {NewName}
      in
         {Wait Handler}
         {Dictionary.put HandlerTable Key Handler}
         %% we must do this 2nd so that the value doesn't
         %% become garbage before the handler has been registered
         {WeakDictionary.put ValueTable Key Value}
      end
      thread
         {ForAll {NewWeakDictionary $ ValueTable}
          proc {$ Key#Value}
             try
                Handler = {Dictionary.get HandlerTable Key}
             in
                {Dictionary.remove HandlerTable Key}
                {Handler Value}
             catch E then
                %% if we catch an exception, we raise it again
                %% in a brand new thread so that the user may see
                %% the corresponding error message, but the
                %% finalization thread is not affected
                thread raise E end end
             end
          end}
      end
   end

   proc {EveryGC P}
      proc {DO _}
         {P}
         {Register {NewName} DO}
      end
   in
      {Register {NewName} DO}
   end
end
