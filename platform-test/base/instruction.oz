%%%
%%% Authors:
%%%   Leif Kornstaedt <kornstae@ps.uni-sb.de>
%%%
%%% Copyright:
%%%   Leif Kornstaedt, 1998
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
export Return
define
   Return =
   instruction([testList(stuck(proc {$}
                                      {proc {$ X}
                                          case X of '|'(_ _) then skip
                                          [] f then skip
                                          else skip
                                          end
                                       end '|'(_ _ ...)}
                                   end)
                         keys: [instruction ofs]
                         xfail: "open records f(... ...) are not implemented: the compiler calls RecordC.tellSize, declared with 2 arguments in lib/main/cp/RecordC.oz, which fails with an arity error")
                match(equal(fun {$}
                               {fun {$ X}
                                   case X of '|'(_ _) then a
                                   else b
                                   end
                                end '#'(...)}
                            end b)
                      keys: [instruction ofs]
                      xfail: "open records f(... ...) are not implemented: the compiler calls RecordC.tellSize, declared with 2 arguments in lib/main/cp/RecordC.oz, which fails with an arity error")])
end
