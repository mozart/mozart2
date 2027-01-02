// Copyright © 2011, Université catholique de Louvain
// All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
//
// *  Redistributions of source code must retain the above copyright notice,
//    this list of conditions and the following disclaimer.
// *  Redistributions in binary form must reproduce the above copyright notice,
//    this list of conditions and the following disclaimer in the documentation
//    and/or other materials provided with the distribution.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
// IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
// ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
// LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
// CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
// SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
// INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
// CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
// ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
// POSSIBILITY OF SUCH DAMAGE.

#ifndef MOZART_MODVALUE_H
#define MOZART_MODVALUE_H

#include "../mozartcore.hh"

#ifndef MOZART_GENERATOR

namespace mozart {

namespace builtins {

//////////////////
// Value module //
//////////////////

class ModValue: public Module {
public:
  ModValue(): Module("Value") {}

  class Dot: public Builtin<Dot> {
  public:
    Dot(): Builtin(".") {}

    static void call(VM vm, In value, In feature, Out result) {
      result = Dottable(value).dot(vm, feature);
    }
  };

  class DotAssign: public Builtin<DotAssign> {
  public:
    DotAssign(): Builtin("dotAssign") {}

    static void call(VM vm, In value, In feature, In newValue) {
      DotAssignable(value).dotAssign(vm, feature, newValue);
    }
  };

  class DotExchange: public Builtin<DotExchange> {
  public:
    DotExchange(): Builtin("dotExchange") {}

    static void call(VM vm, In value, In feature, In newValue, Out oldValue) {
      oldValue = DotAssignable(value).dotExchange(vm, feature, newValue);
    }
  };

  class CatAccess: public Builtin<CatAccess> {
  public:
    CatAccess(): Builtin("catAccess") {}

    static void call(VM vm, In reference, Out result) {
      catHelper(vm, reference,
        [&result] (VM vm, Dottable dottable, RichNode feature) {
          result = dottable.dot(vm, feature);
        },
        [&result] (VM vm, CellLike cellLike) {
          result = cellLike.access(vm);
        }
      );
    }
  };

  class CatAssign: public Builtin<CatAssign> {
  public:
    CatAssign(): Builtin("catAssign") {}

    static void call(VM vm, In reference, In newValue) {
      catHelper(vm, reference,
        [newValue] (VM vm, DotAssignable dotAssignable, RichNode feature) {
          dotAssignable.dotAssign(vm, feature, newValue);
        },
        [newValue] (VM vm, CellLike cellLike) {
          cellLike.assign(vm, newValue);
        }
      );
    }
  };

  class CatExchange: public Builtin<CatExchange> {
  public:
    CatExchange(): Builtin("catExchange") {}

    static void call(VM vm, In reference, In newValue, Out oldValue) {
      catHelper(vm, reference,
        [newValue, &oldValue] (VM vm, DotAssignable dotAssignable,
                               RichNode feature) {
          oldValue = dotAssignable.dotExchange(vm, feature, newValue);
        },
        [newValue, &oldValue] (VM vm, CellLike cellLike) {
          oldValue = cellLike.exchange(vm, newValue);
        }
      );
    }
  };

  class CatAccessOO: public Builtin<CatAccessOO> {
  public:
    CatAccessOO(): Builtin("catAccessOO") {}

    static void call(VM vm, In self, In reference, Out result) {
      catOOHelper(vm, self, reference,
        [&result] (VM vm, Dottable dottable, RichNode feature) {
          result = dottable.dot(vm, feature);
        },
        [&result] (VM vm, CellLike cellLike) {
          result = cellLike.access(vm);
        },
        [&result] (VM vm, ObjectLike self, RichNode attr) {
          result = self.attrGet(vm, attr);
        }
      );
    }
  };

  class CatAssignOO: public Builtin<CatAssignOO> {
  public:
    CatAssignOO(): Builtin("catAssignOO") {}

    static void call(VM vm, In self, In reference, In newValue) {
      catOOHelper(vm, self, reference,
        [newValue] (VM vm, DotAssignable dotAssignable, RichNode feature) {
          dotAssignable.dotAssign(vm, feature, newValue);
        },
        [newValue] (VM vm, CellLike cellLike) {
          cellLike.assign(vm, newValue);
        },
        [newValue] (VM vm, ObjectLike self, RichNode attr) {
          self.attrPut(vm, attr, newValue);
        }
      );
    }
  };

  class CatExchangeOO: public Builtin<CatExchangeOO> {
  public:
    CatExchangeOO(): Builtin("catExchangeOO") {}

    static void call(VM vm, In self, In reference, In newValue, Out oldValue) {
      catOOHelper(vm, self, reference,
        [newValue, &oldValue] (VM vm, DotAssignable dotAssignable,
                               RichNode feature) {
          oldValue = dotAssignable.dotExchange(vm, feature, newValue);
        },
        [newValue, &oldValue] (VM vm, CellLike cellLike) {
          oldValue = cellLike.exchange(vm, newValue);
        },
        [newValue, &oldValue] (VM vm, ObjectLike self, RichNode attr) {
          oldValue = self.attrExchange(vm, attr, newValue);
        }
      );
    }
  };

  class EqEq: public Builtin<EqEq> {
  public:
    EqEq(): Builtin("==") {}

    static void call(VM vm, In left, In right, Out result) {
      result = build(vm, equals(vm, left, right));
    }
  };

  class NotEqEq: public Builtin<NotEqEq> {
  public:
    NotEqEq(): Builtin("\\=") {}

    static void call(VM vm, In left, In right, Out result) {
      result = build(vm, !equals(vm, left, right));
    }
  };

  class Wait: public Builtin<Wait> {
  public:
    Wait(): Builtin("wait") {}

    static void call(VM vm, In value) {
      if (value.isTransient())
        waitFor(vm, value);
    }
  };

  class WaitQuiet: public Builtin<WaitQuiet> {
  public:
    WaitQuiet(): Builtin("waitQuiet") {}

    static void call(VM vm, In value) {
      if (value.isTransient() && !value.is<FailedValue>())
        waitQuietFor(vm, value);
    }
  };

  class WaitNeeded: public Builtin<WaitNeeded> {
  public:
    WaitNeeded(): Builtin("waitNeeded") {}

    static void call(VM vm, In value) {
      if (!DataflowVariable(value).isNeeded(vm))
        waitQuietFor(vm, value);
    }
  };

  class MakeNeeded: public Builtin<MakeNeeded> {
  public:
    MakeNeeded(): Builtin("makeNeeded") {}

    static void call(VM vm, In value) {
      DataflowVariable(value).markNeeded(vm);
    }
  };

  class IsFree: public Builtin<IsFree> {
  public:
    IsFree(): Builtin("isFree") {}

    static void call(VM vm, In value, Out result) {
      result = build(vm, value.isTransient() &&
        !value.is<ReadOnly>() && !value.is<ReadOnlyVariable>() &&
        !value.is<FailedValue>());
    }
  };

  class IsKinded: public Builtin<IsKinded> {
  public:
    IsKinded(): Builtin("isKinded") {}

    static void call(VM vm, In value, Out result) {
      // TODO Update this when we actually have kinded values
      result = build(vm, false);
    }
  };

  class IsFuture: public Builtin<IsFuture> {
  public:
    IsFuture(): Builtin("isFuture") {}

    static void call(VM vm, In value, Out result) {
      result = build(vm, value.is<ReadOnly>() || value.is<ReadOnlyVariable>());
    }
  };

  class IsFailed: public Builtin<IsFailed> {
  public:
    IsFailed(): Builtin("isFailed") {}

    static void call(VM vm, In value, Out result) {
      result = build(vm, value.is<FailedValue>());
    }
  };

  class IsDet: public Builtin<IsDet> {
  public:
    IsDet(): Builtin("isDet") {}

    static void call(VM vm, In value, Out result) {
      result = build(vm, !value.isTransient());
    }
  };

  class ListWalk: public Builtin<ListWalk> {
  public:
    ListWalk(): Builtin("listWalk") {}

    /**
     * Walk the determined part of a list without ever suspending.
     * N is the number of conses walked and Rest the first node that is not a
     * determined cons (nil, an unbound variable, any other value).  If the
     * walked part is cyclic, N is ~1 and Rest is the list itself.
     * Meant to be used in a loop that waits on Rest if it is unbound.
     */
    static void call(VM vm, In list, Out count, Out rest) {
      walk(vm, list, false, count, rest);
    }
  };

  class StringWalk: public Builtin<StringWalk> {
  public:
    StringWalk(): Builtin("stringWalk") {}

    /**
     * Like listWalk, but also stops at the first cons whose head is not a
     * determined character: Rest is then that cons.
     */
    static void call(VM vm, In list, Out count, Out rest) {
      walk(vm, list, true, count, rest);
    }
  };

  class Status: public Builtin<Status> {
  public:
    Status(): Builtin("status") {}

    static void call(VM vm, In value, Out result) {
      if (value.isTransient()) {
        if (value.is<ReadOnly>() || value.is<ReadOnlyVariable>())
          result = Atom::build(vm, "future");
        else if (value.is<FailedValue>())
          result = Atom::build(vm, "failed");
        else
          result = Atom::build(vm, "free");
      } else {
        result = buildTuple(vm, "det", OptVar::build(vm));
      }
    }
  };

  class TypeOf: public Builtin<TypeOf> {
  public:
    TypeOf(): Builtin("type") {}

    static void call(VM vm, In value, Out result) {
      if (value.isTransient())
        waitFor(vm, value);

      result = build(vm, value.type()->getTypeAtom(vm));
    }
  };

  class IsNeeded: public Builtin<IsNeeded> {
  public:
    IsNeeded(): Builtin("isNeeded") {}

    static void call(VM vm, In value, Out result) {
      result = build(vm, DataflowVariable(value).isNeeded(vm));
    }
  };

  class LowerEqual: public Builtin<LowerEqual> {
  public:
    LowerEqual(): Builtin("=<") {}

    static void call(VM vm, In left, In right, Out result) {
      result = build(vm, Comparable(left).compare(vm, right) <= 0);
    }
  };

  class LowerThan: public Builtin<LowerThan> {
  public:
    LowerThan(): Builtin("<") {}

    static void call(VM vm, In left, In right, Out result) {
      result = build(vm, Comparable(left).compare(vm, right) < 0);
    }
  };

  class GreaterEqual: public Builtin<GreaterEqual> {
  public:
    GreaterEqual(): Builtin(">=") {}

    static void call(VM vm, In left, In right, Out result) {
      result = build(vm, Comparable(left).compare(vm, right) >= 0);
    }
  };

  class GreaterThan: public Builtin<GreaterThan> {
  public:
    GreaterThan(): Builtin(">") {}

    static void call(VM vm, In left, In right, Out result) {
      result = build(vm, Comparable(left).compare(vm, right) > 0);
    }
  };

  class HasFeature: public Builtin<HasFeature> {
  public:
    HasFeature(): Builtin("hasFeature") {}

    static void call(VM vm, In record, In feature, Out result) {
      result = build(vm, Dottable(record).hasFeature(vm, feature));
    }
  };

  class CondSelect: public Builtin<CondSelect> {
  public:
    CondSelect(): Builtin("condSelect") {}

    static void call(VM vm, In record, In feature, In def, Out result) {
      result = Dottable(record).condSelect(vm, feature, def);
    }
  };

  class MakeFailed: public Builtin<MakeFailed> {
  public:
    MakeFailed(): Builtin("failedValue") {}

    static void call(VM vm, In exception, Out result) {
      result = FailedValue::build(vm, exception.getStableRef(vm));
    }
  };

  class MakeReadOnly: public Builtin<MakeReadOnly> {
  public:
    MakeReadOnly(): Builtin("readOnly") {}

    static void call(VM vm, In variable, Out result) {
      result = ReadOnly::newReadOnly(vm, variable);
    }
  };

  class NewReadOnly: public Builtin<NewReadOnly> {
  public:
    NewReadOnly(): Builtin("newReadOnly") {}

    static void call(VM vm, Out result) {
      result = ReadOnlyVariable::build(vm);
    }
  };

  class BindReadOnly: public Builtin<BindReadOnly> {
  public:
    BindReadOnly(): Builtin("bindReadOnly") {}

    static void call(VM vm, In readOnly, In value) {
      BindableReadOnly(readOnly).bindReadOnly(vm, value);
    }
  };

private:
  static bool isCharValue(RichNode head) {
    if (head.type() != SmallInt::type())
      return false;
    nativeint c = head.as<SmallInt>().value();
    return (c >= 0 && c < 0xd800) || (c >= 0xe000 && c < 0x110000);
  }

  static void walk(VM vm, RichNode list, bool charsOnly,
                   UnstableNode& count, UnstableNode& rest) {
    ::mozart::internal::ListCycleDetector cycle(list);
    nativeint n = 0;

    while (list.type() == Cons::type()) {
      auto cons = list.as<Cons>();
      if (charsOnly && !isCharValue(RichNode(*cons.getHead())))
        break;
      list = RichNode(*cons.getTail());
      n++;
      if (cycle.step(list)) {
        count = build(vm, (nativeint) -1);
        rest.copy(vm, list);
        return;
      }
    }

    count = build(vm, n);
    rest.copy(vm, list);
  }

  template <class FDotAssignable, class FCellLike, class FOther>
  static void catHelperBase(VM vm, RichNode value,
                            const FDotAssignable& fDotAssignable,
                            const FCellLike& fCellLike,
                            const FOther& fOther) {
    using namespace patternmatching;

    RichNode dotAssignable, feature;

    if (matchesSharp(vm, value, capture(dotAssignable), capture(feature)))
      fDotAssignable(vm, dotAssignable, feature);
    else if (CellLike(value).isCell(vm))
      fCellLike(vm, value);
    else
      fOther(vm, value);
  }

  template <class FDotAssignable, class FCellLike>
  static void catHelper(VM vm, RichNode value,
                        const FDotAssignable& fDotAssignable,
                        const FCellLike& fCellLike) {
    catHelperBase(vm, value,
      fDotAssignable, fCellLike,
      [] (VM vm, RichNode value) {
        raiseTypeError(vm, "Cell or A#I or D#F", value);
      }
    );
  }

  template <class FDotAssignable, class FCellLike, class FObjectLike>
  static void catOOHelper(VM vm, RichNode self, RichNode value,
                          const FDotAssignable& fDotAssignable,
                          const FCellLike& fCellLike,
                          const FObjectLike& fObjectLike) {
    catHelperBase(vm, value,
      fDotAssignable, fCellLike,
      [self, &fObjectLike] (VM vm, RichNode value) {
        fObjectLike(vm, self, value);
      }
    );
  }
};

}

}

#endif // MOZART_GENERATOR

#endif // MOZART_MODVALUE_H
