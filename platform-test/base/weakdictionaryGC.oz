functor
import
   System(gcDo)
export
   Return
define
   proc{RunGC Stop}
      if {Not {IsDet Stop}} then
         {System.gcDo}
         {Delay 10}
         {RunGC Stop}
      end
   end

   % Checks for bugs 593 & 596.  (Mozart 1 wrote WD.K:=V; a Mozart 2 weak
   % dictionary is a chunk without that syntax, so WeakDictionary.put is used.)
   proc{Appear}
      S WD={NewWeakDictionary S}
      StopGC
   in
      thread {RunGC StopGC} end
      {WeakDictionary.put WD gc {NewName}}
      case S of (gc#_)|_ then skip end
      StopGC=unit
   end

   proc{Key}
      S WD={NewWeakDictionary S}
      D={NewDictionary}
      Key={NewName}
      StopGC
   in
      thread {RunGC StopGC} end
      D.Key:=proc{$} skip end
      {WeakDictionary.put WD Key {NewName}}
      case S of (_#_)|_ then skip end
      StopGC=unit
   end

   Return = weakdictionary([appear(Appear keys:[dictionary])
                            key(Key keys:[dictionary])
                           ])
end
