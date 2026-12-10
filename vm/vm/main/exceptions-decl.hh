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

#ifndef MOZART_EXCEPTIONS_DECL_H
#define MOZART_EXCEPTIONS_DECL_H

#include <setjmp.h>

#include "core-forward-decl.hh"
#include "store-decl.hh"

// Mozart exceptions are implemented with setjmp/longjmp, and rely on longjmp
// not running the destructors of the frames it skips (see utils.hh).  On
// Windows, MinGW-w64's longjmp unwinds the stack with SEH, which runs C++
// cleanups and crashes.  GCC's builtins never unwind.
#if defined(_WIN32) && defined(__GNUC__)
#  define MOZART_SETJMP(buffer) __builtin_setjmp(buffer)
#  define MOZART_LONGJMP(buffer) __builtin_longjmp(buffer, 1)
#else
#  define MOZART_SETJMP(buffer) setjmp(buffer)
#  define MOZART_LONGJMP(buffer) longjmp(buffer, 1)
#endif

namespace mozart {

#if defined(_WIN32) && defined(__GNUC__)
typedef void* JumpBuffer[5]; // as required by __builtin_setjmp
#else
typedef jmp_buf JumpBuffer;
#endif

enum class ExceptionKind {
  ekFail, ekWaitBefore, ekWaitQuietBefore, ekRaise
};

struct ExceptionHandler {
  JumpBuffer jumpBuffer;
  ExceptionHandler* nextHandler;
};

class GlobalExceptionMechanism {
public:
  GlobalExceptionMechanism(): _topHandler(nullptr),
    _exceptionKind(ExceptionKind::ekFail), _dataNode(nullptr) {}

  void pushHandler(ExceptionHandler& handler) {
    handler.nextHandler = _topHandler;
    _topHandler = &handler;
  }

  void popHandler(ExceptionHandler& handler) {
    assert(_topHandler == &handler);
    popHandler();
  }

  void popHandler() {
    _topHandler = _topHandler->nextHandler;
  }

  void MOZART_NORETURN throwException(ExceptionKind kind,
                                      StableNode* dataNode) {
    _exceptionKind = kind;
    _dataNode = dataNode;
    rethrow();
  }

  void MOZART_NORETURN rethrow() {
    ExceptionHandler* handler = _topHandler;
    assert(handler != nullptr);
    _topHandler = handler->nextHandler;
    MOZART_LONGJMP(handler->jumpBuffer);
  }

  /* Runs body() with a handler record pushed: returns true if body()
   * returned, false if it threw (rethrow() popped the record).  Use
   * mozartTry() instead: this is the only function of Mozart that calls
   * setjmp, and it must stay that way (see mozartTry() for why).
   *
   * Never inlined, so that its frame is distinct from the frame of the
   * caller of mozartTry(), where the state of the body lives.  It has no
   * locals besides the handler record and its parameters, none of which
   * is changed after the setjmp, and it reads none of them after the
   * longjmp.  The body is taken by value so that the compiler can keep the
   * references it captures in registers. */
  template <class Body>
  __attribute__((noinline))
  bool runProtected(Body body) {
    ExceptionHandler handler;
    if (MOZART_SETJMP(handler.jumpBuffer) != 0)
      return false;
    pushHandler(handler);
    body();
    popHandler(handler);
    return true;
  }

  ExceptionKind getExceptionKind() {
    return _exceptionKind;
  }

  StableNode* getDataNode() {
    return _dataNode;
  }

  StableNode* getWaiteeNode() {
    assert(_exceptionKind == ExceptionKind::ekWaitBefore ||
      _exceptionKind == ExceptionKind::ekWaitQuietBefore);
    return _dataNode;
  }

  StableNode* getExceptionNode() {
    assert(_exceptionKind == ExceptionKind::ekRaise);
    return _dataNode;
  }

private:
  ExceptionHandler* _topHandler;
  ExceptionKind _exceptionKind;
  StableNode* _dataNode;
};

inline
void MOZART_NORETURN fail(VM vm);

inline
void MOZART_NORETURN fail(VM vm, RichNode info);

inline
void MOZART_NORETURN waitFor(VM vm, RichNode waitee);

inline
void MOZART_NORETURN waitQuietFor(VM vm, RichNode waitee);

inline
void MOZART_NORETURN raise(VM vm, RichNode exception);

/**
 * Mozart's try-catch: runs body(); if it throws a Mozart exception (fail,
 * waitFor, waitQuietFor, raise...), runs handler(kind, node) instead of the
 * rest of the body, with the kind of the exception and its data node:
 *
 *   mozartTry(vm, [&] {
 *     ...                    // may throw
 *   }, [&](ExceptionKind kind, StableNode* node) {
 *     ...                    // may MOZART_RETHROW(vm)
 *   });
 *
 * The handler runs after the handler record of the body was popped: an
 * exception thrown by the handler, or MOZART_RETHROW(vm), goes to the
 * enclosing mozartTry().  A `return` in the body only ends the body.  To
 * give a result, the body and the handler set a variable that they capture.
 *
 * Why lambdas: Mozart exceptions are setjmp/longjmp, and C11 7.13.2.1p3
 * says that the non-volatile local variables of the function that calls
 * setjmp, changed between the setjmp and the longjmp, are indeterminate
 * after the longjmp.  In practice, those that live in registers get back
 * their values at the time of the setjmp.  A try-catch macro puts the
 * setjmp in the function that uses it, and the catch clause then reads
 * stale locals: this happened twice (the backup PC of Thread::run(), the
 * current pair of StructuralDualWalk::run()), and GCC's -Wclobbered
 * detects neither.  Here, the only function that calls setjmp is
 * GlobalExceptionMechanism::runProtected(), which keeps no state of its
 * own: the state shared by the body and the handler is made of locals of
 * the caller of mozartTry(), captured by reference, which the standard
 * guarantees to be up to date after the longjmp.  The locals of the body
 * itself are dead after the longjmp.
 *
 * Do not call setjmp anywhere else: the test check-setjmp enforces it.
 */
template <class Body, class Handler>
inline
void mozartTry(VM vm, Body&& body, Handler&& handler);

}

#define MOZART_TRY(vm) \
  do { \
    ::mozart::ExceptionHandler __Mozart_exc_handler; \
    if (MOZART_SETJMP(__Mozart_exc_handler.jumpBuffer) == 0) { \
      (vm)->getGlobalExceptionMechanism().pushHandler(__Mozart_exc_handler);

#define MOZART_CATCH(vm, kind, node) \
      (vm)->getGlobalExceptionMechanism().popHandler(__Mozart_exc_handler); \
    } else { \
      auto __attribute__((unused)) kind = \
        (vm)->getGlobalExceptionMechanism().getExceptionKind(); \
      auto __attribute__((unused)) node = \
        (vm)->getGlobalExceptionMechanism().getDataNode(); \

#define MOZART_ENDTRY(vm) \
    } \
  } while (false)

#define MOZART_RETHROW(vm) \
  do { \
    (vm)->getGlobalExceptionMechanism().rethrow(); \
  } while (false)

#define MOZART_RETURN_IN_TRY(vm, value) \
  do { \
    auto __Mozart_exc_value = (value); \
    (vm)->getGlobalExceptionMechanism().popHandler(); \
    return __Mozart_exc_value; \
  } while (false)

#endif // MOZART_EXCEPTIONS_DECL_H
