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

#ifndef MOZART_RUNNABLE_H
#define MOZART_RUNNABLE_H

#include "mozartcore.hh"

#ifndef MOZART_GENERATOR

namespace mozart {

///////////////////////
// IntermediateState //
///////////////////////

IntermediateState::IntermediateState(VM vm) {
  _list.push_front_new(vm, vm, unit);
  _last = _list.begin();
}

IntermediateState::IntermediateState(VM vm, GR gr, IntermediateState& from) {
  assert(from._last == from._list.begin());

  for (auto iter = from._list.begin(); iter != from._list.end(); ++iter) {
    _list.push_back_new(vm);
    gr->copyUnstableNode(_list.back(), *iter);
  }

  _last = _list.begin();
}

void IntermediateState::reset(VM vm, CheckPoint checkPoint) {
  _last = checkPoint;
  _list.remove_after(vm, checkPoint, _list.end());
}

void IntermediateState::reset(VM vm) {
  reset(vm, _list.begin());
}

template <typename... Args>
bool IntermediateState::fetch(VM vm, const char* identity, Args... args) {
  auto iter = _last + 1;
  if (iter == _list.end()) {
    return false;
  } else if (patternmatching::matchesTuple(vm, *iter, identity, args...)) {
    _last = iter;
    return true;
  } else {
    return false;
  }
}

template <typename... Args>
void IntermediateState::store(VM vm, const char* identity, Args&&... args) {
  _list.push_back_new(vm, vm,
                      buildTuple(vm, identity, std::forward<Args>(args)...));
  ++_last;
}

template <typename... Args>
void IntermediateState::resetAndStore(VM vm, CheckPoint checkPoint,
                                      const char* identity, Args&&... args) {
  reset(vm, checkPoint);
  store(vm, identity, std::forward<Args>(args)...);
}

void IntermediateState::rewind(VM vm) {
  _last = _list.begin();
}

//////////////
// Runnable //
//////////////

Runnable::Runnable(VM vm, Space* space, ThreadPriority priority) :
  vm(vm), _space(space), _priority(priority),
  _runnable(false), _suspended(false), _terminated(false), _dead(false),
  _resumeCount(0),
  _raiseOnBlock(false), _intermediateState(vm),
  _replicate(nullptr) {

  _reification.init(vm, ReifiedThread::build(vm, this));

  _space->notifyThreadCreated();

  vm->aliveThreads.insert(this);
}

Runnable::Runnable(GR gr, Runnable& from) :
  vm(gr->vm), _intermediateState(vm, gr, from._intermediateState),
  _replicate(nullptr) {

  gr->copySpace(_space, from._space);
  _priority = from._priority;
  _runnable = from._runnable;
  _suspended = from._suspended;
  _terminated = from._terminated;
  _dead = from._dead;
  _resumeCount = from._resumeCount;

  _raiseOnBlock = from._raiseOnBlock;

  _reification.init(vm, ReifiedThread::build(vm, this));

  if (!_dead)
    vm->aliveThreads.insert(this);
}

void Runnable::setPriority(ThreadPriority priority) {
  if (priority != _priority) {
    _priority = priority;

    if (_runnable && !_suspended && vm->getCurrentThread() != this)
      vm->threadPool.reschedule(this);
  }
}

void Runnable::resume(bool skipSchedule) {
  assert(!_dead && !_terminated);
  assert(!_runnable);

  _runnable = true;
  _resumeCount++;
  _space->notifyThreadResumed();

  if (!skipSchedule && !_suspended)
    vm->getThreadPool().schedule(this);
}

void Runnable::suspendScheduling() {
  if (_suspended || _terminated || _dead)
    return;

  _suspended = true;

  // The current thread is not in the pool; it stops when it gets control back
  if (_runnable && vm->getCurrentThread() != this)
    vm->getThreadPool().unschedule(this);
}

void Runnable::resumeScheduling() {
  if (!_suspended)
    return;

  _suspended = false;

  if (_runnable && !_terminated && !_dead && vm->getCurrentThread() != this)
    vm->getThreadPool().schedule(this);
}

void Runnable::suspend(bool skipUnschedule) {
  assert(!_dead && !_terminated);
  assert(_runnable);

  _runnable = false;
  _space->notifyThreadSuspended();

  if (!skipUnschedule)
    vm->getThreadPool().unschedule(this);
}

namespace internal {
  /** Home space of a variable, or nullptr if it is unknown */
  inline
  Space* getVariableHome(RichNode variable) {
    if (variable.is<OptVar>())
      return variable.as<OptVar>().home();
    else if (variable.is<Variable>())
      return variable.as<Variable>().home();
    else if (variable.is<ReadOnlyVariable>())
      return variable.as<ReadOnlyVariable>().home();
    else if (variable.is<ReflectiveVariable>())
      return variable.as<ReflectiveVariable>().home();
    else if (variable.is<ReadOnly>())
      return getVariableHome(*variable.as<ReadOnly>().getUnderlying());
    else
      return nullptr;
  }
}

void Runnable::suspendOnVar(VM vm, RichNode variable, bool skipUnschedule) {
  assert(variable.isTransient() && !variable.is<FailedValue>());

  // Before addToSuspendList(), which may turn an OptVar into a Variable
  Space* varHome = internal::getVariableHome(variable);

  suspend(skipUnschedule);

  DataflowVariable(variable).addToSuspendList(vm, _reification);

  if (varHome != nullptr)
    getSpace()->notifyThreadSuspendedOnVar(this, varHome);
}

void Runnable::kill() {
  assert(!_dead && !_terminated);

  dispose();
}

Runnable* Runnable::gCollectOuter(GC gc) {
  if (_replicate != nullptr) {
    return _replicate;
  } else {
    _replicate = gCollect(gc);
    return _replicate;
  }
}

Runnable* Runnable::sCloneOuter(SC sc) {
  if (_replicate != nullptr) {
    return _replicate;
  } else if (getSpace()->shouldBeCloned()) {
    _replicate = sClone(sc);
    return _replicate;
  } else {
    return this;
  }
}

void Runnable::restoreAfterGR() {
  _replicate = nullptr;
}

void Runnable::terminate() {
  assert(!_dead && !_terminated);
  assert(_runnable);

  _runnable = false;
  _terminated = true;

  _space->notifyThreadTerminated();

  dispose();
}

void Runnable::dispose() {
  _runnable = false;
  _dead = true;

  vm->aliveThreads.remove(this);
}

}

#endif // MOZART_GENERATOR

#endif // MOZART_RUNNABLE_H
