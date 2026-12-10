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

#ifndef MOZART_EMULATE_H
#define MOZART_EMULATE_H

#include "mozartcore.hh"

#include <utility>
#include <stack>
#include <cassert>

namespace mozart {

struct DebugEntry {
  StableNode* file;
  size_t lineNumber;
  size_t columnNumber;
  StableNode* kind;
  bool valid;

  DebugEntry();
  DebugEntry(DebugEntry&&);
  DebugEntry(const DebugEntry&) = delete;
  DebugEntry& operator=(DebugEntry&&);
  DebugEntry& operator=(const DebugEntry&) = delete;

  DebugEntry(GR gr, const DebugEntry& other);
};

/**
 * Entry of a thread stack
 */
struct StackEntry {
  /** Create a regular stack entry */
  StackEntry(StableNode* abstraction, ProgramCounter PC, size_t yregCount,
    StaticArray<UnstableNode> yregs, StaticArray<StableNode> gregs,
    StaticArray<StableNode> kregs, DebugEntry&& debugEntry):
    abstraction(abstraction), PC(PC), yregCount(yregCount),
    yregs(yregs), gregs(gregs), kregs(kregs), debugEntry(std::move(debugEntry)) {}

  /** Create a catch stack entry */
  StackEntry(ProgramCounter PC, DebugEntry&& debugEntry):
    abstraction(nullptr), PC(PC), yregCount(0),
    yregs(nullptr), gregs(nullptr), kregs(nullptr), debugEntry(std::move(debugEntry)) {}

  inline
  StackEntry(GR gr, StackEntry& from);

  inline
  void beforeGR(VM vm, StableNode*& abs);

  inline
  void afterGR(VM vm, StableNode*& abs);

  bool isExceptionHandler() {
    return abstraction == nullptr;
  }

  StableNode* abstraction; // nullptr means this is an exception handler

  union {
    ProgramCounter PC;       // Normal
    std::ptrdiff_t PCOffset; // During GR
  };

  // The following is meaningfull only for regular stack entries

  size_t yregCount;
  StaticArray<UnstableNode> yregs;

  StaticArray<StableNode> gregs; // Irrelevant during GR
  StaticArray<StableNode> kregs; // Irrelevant during GR

  // Debugging information
  DebugEntry debugEntry;
};

/**
 * Thread stack with frames and exception handlers
 */
class ThreadStack: public VMAllocatedList<StackEntry> {
public:
  void pushExceptionHandler(VM vm, ProgramCounter PC, DebugEntry&& entry) {
    push_front_new(vm, PC, std::move(entry));
  }

  void popExceptionHandler(VM vm, DebugEntry& entry) {
    assert(front().isExceptionHandler());
    entry = std::move(front().debugEntry);
    remove_front(vm);
  }

  inline
  bool findExceptionHandler(VM vm, StableNode*& abstraction,
                            ProgramCounter& PC, size_t& yregCount,
                            StaticArray<UnstableNode>& yregs,
                            StaticArray<StableNode>& gregs,
                            StaticArray<StableNode>& kregs);

  inline
  UnstableNode buildStackTrace(VM vm, StableNode* abstraction,
                               ProgramCounter PC,
                               const DebugEntry& debugEntry);
};

class XRegArray {
public:
  XRegArray() : _array(nullptr, 0), _size(0) {}

  void init(VM vm, size_t initialSize) {
    assert(_array == nullptr);
    allocArray(vm, initialSize);

    for (size_t i = 0; i < initialSize; i++)
      _array[i].init(vm);
  }

  void grow(VM vm, size_t newSize, size_t elemsToKeep) {
    if (newSize <= _size)
      return;

    StaticArray<UnstableNode> oldArray = _array;
    size_t oldSize = _size;

    allocArray(vm, newSize);

    for (size_t i = 0; i < elemsToKeep; i++)
      _array[i] = std::move(oldArray[i]); // freed just below, so that's OK

    freeArray(vm, oldArray, oldSize);

    for (size_t i = elemsToKeep; i < newSize; i++)
      _array[i].init(vm);
  }

  void release(VM vm) {
    freeArray(vm, _array, _size);
    _array = nullptr;
    _size = 0;
  }

  size_t size() {
    return _size;
  }

  UnstableNode& operator[](size_t index) {
    return _array[index];
  }

  StaticArray<UnstableNode> getArray() {
    return _array;
  }
private:
  void allocArray(VM vm, size_t size) {
    _array = vm->newStaticArray<UnstableNode>(size);
    _size = size;
  }

  void freeArray(VM vm, StaticArray<UnstableNode> array, size_t size) {
    vm->deleteStaticArray<UnstableNode>(array, size);
  }

  StaticArray<UnstableNode> _array;
  size_t _size;
};

/**
 * Lightweight thread.
 * The Thread class contains the information about the execution of a
 * lightweight thread. It contains the main emulator loop.
 */
class Thread : public Runnable {
private:
  typedef Runnable Super;

  static constexpr size_t InitXRegisters = 64;
public:
  Thread(VM vm, Space* space, RichNode abstraction,
         bool createSuspended = false);

  Thread(VM vm, Space* space, RichNode abstraction,
         size_t argc, RichNode args[],
         bool createSuspended = false);

  inline
  Thread(GR gr, Thread& from);

  void run();

  void kill() {
    Super::kill();
  }

public:
  StableNode& getTerminationVar() {
    return _terminationVar;
  }

  void injectException(StableNode* exception) {
    injectedException = exception;

    // As in Mozart 1, an injected exception also undoes Thread.suspend
    resumeScheduling();

    if (!isRunnable())
      resume();
  }

public:
  void beforeGR();
  void afterGR();

  Runnable* gCollect(GC gc);
  Runnable* sClone(SC sc);

protected:
  inline
  void terminate();

  void dispose() {
    xregs.release(vm);

    while (!stack.empty()) {
      StackEntry& entry = stack.front();
      if (entry.yregCount != 0)
        vm->deleteStaticArray<UnstableNode>(entry.yregs, entry.yregCount);
      stack.remove_front(vm);
    }

    Super::dispose();
  }
public:
  void dump();
private:
  inline
  void constructor(VM vm, RichNode abstraction,
                   size_t argc, RichNode args[],
                   bool createSuspended);

  inline
  void pushFrame(VM vm, StableNode* abstraction,
                 ProgramCounter PC, size_t yregCount,
                 StaticArray<UnstableNode> yregs,
                 StaticArray<StableNode> gregs,
                 StaticArray<StableNode> kregs,
                 DebugEntry&& debugEntry);

  inline
  void popFrame(VM vm, StableNode*& abstraction,
                ProgramCounter& PC, size_t& yregCount,
                StaticArray<UnstableNode>& yregs,
                StaticArray<StableNode>& gregs,
                StaticArray<StableNode>& kregs,
                DebugEntry& debugEntry);

  /* Thread::run() reads its frame state (abstraction, PC, yregCount, yregs,
   * gregs, kregs, debugEntry) in the catch of its MOZART_TRY, after the
   * longjmp of a Mozart exception, although the opcodes change them after
   * the setjmp.  This only works because their addresses escape into the
   * functions below: they then live in memory, and are reloaded after the
   * second return of setjmp.  If they were promoted to registers, the
   * catch would see their values at the time of the setjmp (as happened to
   * the backup PC, which is volatile for that reason).  These functions
   * must therefore never be inlined into run(). */
  __attribute__((noinline))
  void call(RichNode target, size_t actualArity, bool isTailCall,
            VM vm, StableNode*& abstraction,
            ProgramCounter& PC, size_t& yregCount,
            XRegArray* xregs,
            StaticArray<UnstableNode>& yregs,
            StaticArray<StableNode>& gregs,
            StaticArray<StableNode>& kregs,
            DebugEntry&& debugEntry,
            bool& preempted,
            std::ptrdiff_t opcodeArgCount = 2);

  __attribute__((noinline))
  void sendMsg(RichNode target, RichNode labelOrArity, size_t width,
               bool isTailCall,
               VM vm, StableNode*& abstraction,
               ProgramCounter& PC, size_t& yregCount,
               XRegArray* xregs,
               StaticArray<UnstableNode>& yregs,
               StaticArray<StableNode>& gregs,
               StaticArray<StableNode>& kregs,
               DebugEntry&& debugEntry,
               bool& preempted);

  inline
  void doGetCallInfo(VM vm, RichNode& target, size_t& arity,
                     ProgramCounter& start, size_t& Xcount,
                     StaticArray<StableNode>& Gs,
                     StaticArray<StableNode>& Ks);

  inline
  void derefReflectiveTarget(VM vm, RichNode& target);

  void patternMatch(VM vm, RichNode value, RichNode patterns,
                    StableNode*& abstraction,
                    ProgramCounter& PC, size_t& yregCount,
                    XRegArray* xregs,
                    StaticArray<UnstableNode>& yregs,
                    StaticArray<StableNode>& gregs,
                    StaticArray<StableNode>& kregs,
                    bool& preempted);

  __attribute__((noinline))
  void applyFail(VM vm, RichNode info,
                 StableNode*& abstraction,
                 ProgramCounter& PC, size_t& yregCount,
                 XRegArray* xregs,
                 StaticArray<UnstableNode>& yregs,
                 StaticArray<StableNode>& gregs,
                 StaticArray<StableNode>& kregs,
                 DebugEntry&& debugEntry);

  __attribute__((noinline))
  void applyWaitBefore(VM vm, RichNode waitee, bool isQuiet,
                       StableNode*& abstraction,
                       ProgramCounter& PC, size_t& yregCount,
                       XRegArray* xregs,
                       StaticArray<UnstableNode>& yregs,
                       StaticArray<StableNode>& gregs,
                       StaticArray<StableNode>& kregs,
                       DebugEntry&& debugEntry);

  __attribute__((noinline))
  void applyRaise(VM vm, RichNode exception,
                  StableNode*& abstraction,
                  ProgramCounter& PC, size_t& yregCount,
                  XRegArray* xregs,
                  StaticArray<UnstableNode>& yregs,
                  StaticArray<StableNode>& gregs,
                  StaticArray<StableNode>& kregs,
                  DebugEntry&& debugEntry);

  UnstableNode preprocessException(VM vm, RichNode exception,
                                   StableNode* abstraction,
                                   ProgramCounter PC,
                                   StaticArray<StableNode>& kregs,
                                   const DebugEntry& debugEntry);

  XRegArray xregs;
  ThreadStack stack;
  StableNode* injectedException;
  StableNode _terminationVar;
};

}

#endif // MOZART_EMULATE_H
