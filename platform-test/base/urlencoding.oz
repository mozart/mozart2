%%%
%%% The escape sequences of urls, for all Unicode characters
%%%

functor
import
   Module
   OS
   Pickle
   URL
export
   Return
define
   EWithGrave = 0xE8
   Nihon = [0x65E5 0x672C]
   Emoji = 0x1F600

   %% URL.make decodes, URL.toString encodes
   fun {Encode S}
      {URL.toString url(path:[S])}
   end
   fun {Decode S}
      {URL.make S}.path.1
   end

   Return =
   urlEncoding(
      [latin1(equal(fun {$} {Encode [&a EWithGrave & &b]} end
                    "a%c3%a8%20b")
              keys:[url])
       unicode(equal(fun {$} {Encode &a|Nihon} end
                     "a%e6%97%a5%e6%9c%ac")
               keys:[url])
       mixed(equal(fun {$} {Encode [EWithGrave 0x65E5 Emoji]} end
                   "%c3%a8%e6%97%a5%f0%9f%98%80")
             keys:[url])
       decodeUTF8(equal(fun {$} {Decode "%C3%A8%e6%97%a5x%f0%9f%98%80"} end
                        [EWithGrave 0x65E5 &x Emoji])
                  keys:[url])
       decodeLatin1(equal(fun {$} {Decode "a%e8b%E8"} end
                          [&a EWithGrave &b EWithGrave])
                    keys:[url])
       %% overlong, surrogate and truncated sequences are not UTF-8
       decodeInvalid(equal(fun {$}
                              {Map ["%c0%af" "%ed%a0%80" "%e6%97"] Decode}
                           end
                           [[0xC0 0xAF] [0xED 0xA0 0x80] [0xE6 0x97]])
                     keys:[url])
       roundTrip(proc {$}
                    for S in [Nihon [EWithGrave] [Emoji EWithGrave]
                              "a b%c" 0x430|"/?#"] do
                       {Decode {Encode S}} = S
                    end
                 end
                 keys:[url])
       %% Module loading encodes the url of the functor; the emulator
       %% decodes it as UTF-8
       load(proc {$}
               %% OS.tmpnam has braces, which are special in urls
               Base = {Filter {VirtualString.toString {OS.tmpnam}}
                       fun {$ C} C \= &{ andthen C \= &} end}
            in
               for S in [Nihon [EWithGrave] [Emoji EWithGrave]] do
                  Name = Base#S#'.ozf'
                  M
               in
                  {Pickle.save functor export x:X define X=42 end Name}
                  try
                     M = {{New Module.manager init} link(url:Name $)}
                     M.x = 42
                  finally
                     _ = {OS.system 'rm -f \''#Name#'\''}
                  end
               end
            end
            keys:[url module])])
end
