%% Behaviour of the properties of doc/mozart-1.4/system/property.sgml
%% (existence is checked by doc/properties.oz).

functor
import
   Property
export
   Return
define
   %% Fail unless Proc raises an exception.
   proc {ExpectRaise Proc}
      Raised = try {Proc} false catch _ then true end
   in
      if {Not Raised} then raise expectedAnException end end
   end

   %% Fail unless the property has the given value
   proc {Check P V}
      if {Property.get P} \= V then raise wrongValue(P {Property.get P}) end end
   end

   %% Set P to V, check it, and restore the old value
   proc {RoundTrip P V}
      Old = {Property.get P}
   in
      {Property.put P V}
      {Check P V}
      {Property.put P Old}
      {Check P Old}
   end

   Return =
   properties([
      limits(proc {$}
                Max = {Property.get 'limits.int.max'}
                Min = {Property.get 'limits.int.min'}
             in
                if {IsInt Max} andthen {IsInt Min} then skip
                else raise notInts end end
                {Check 'limits.int.max' Max}
                if Max + 1 > Max andthen Max + 1 - 1 == Max then skip
                else raise noBigInt end end
                if Min - 1 < Min andthen Min - 1 + 1 == Min then skip
                else raise noBigInt end end
                if {Property.get 'limits.bytecode.xregisters'} > 0 then skip
                else raise noXRegisters end end
                {ExpectRaise proc {$} {Property.put 'limits.int.max' 0} end}
                {ExpectRaise proc {$}
                                {Property.put 'limits.bytecode.xregisters' 0}
                             end}
             end
             keys:[property limits])

      print(proc {$}
               {Check 'print.verbose' false}
               {Check 'print.scientificFloats' false}
               {Check 'print.floatPrecision' 5}
               {RoundTrip 'print.verbose' true}
               {RoundTrip 'print.scientificFloats' true}
               {RoundTrip 'print.floatPrecision' 8}
               {RoundTrip 'print.width' 30}
               {RoundTrip 'print.depth' 30}
            end
            keys:[property print])

      errors(proc {$}
                if {IsProcedure {Property.get 'errors.toplevel'}} then skip
                else raise notAProcedure end end
                if {IsProcedure {Property.get 'errors.subordinate'}} then skip
                else raise notAProcedure end end
                {RoundTrip 'errors.toplevel' proc {$} skip end}
                {RoundTrip 'errors.subordinate' proc {$} skip end}
             end
             keys:[property errors])

      marshaler(proc {$}
                   case {Property.get 'marshaler.version'}
                   of A#B andthen {IsInt A} andthen {IsInt B} then skip
                   else raise notAHashTuple end end
                   {ExpectRaise proc {$}
                                   {Property.put 'marshaler.version' 1#1}
                                end}
                end
                keys:[property marshaler])
   ])
end
