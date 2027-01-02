%%%
%%% The errors of operations on files name the file
%%%

functor
import
   OS
export
   Return
define
   Missing = "/no/such/file"

   proc {NamesFile P Call}
      try {P} raise noError end
      catch system(os(os !Call Number Description) ...) then
         true = Number \= 0
         true = {List.isPrefix {Reverse {Append ": " Missing}}
                 {Reverse {AtomToString Description}}}
      end
   end

   Return =
   osErrors([fopen(proc {$}
                      {NamesFile proc {$} {OS.fopen Missing "r" _} end 'fopen'}
                   end
                   keys:[os file])
             chDir(proc {$}
                      {NamesFile proc {$} {OS.chDir Missing} end 'chdir'}
                   end
                   keys:[os file])
             getDir(proc {$}
                       {NamesFile proc {$} {OS.getDir Missing _} end 'getDir'}
                    end
                    keys:[os file])])
end
