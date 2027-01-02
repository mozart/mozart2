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

#ifndef MOZART_BOOSTENV_DECL_H
#define MOZART_BOOSTENV_DECL_H

#include <mozart.hh>

#include <ctime>
#include <cstdio>
#include <cerrno>
#include <forward_list>

#include <boost/thread.hpp>

#include <boost/asio.hpp>
#include <boost/chrono/process_cpu_clocks.hpp>
#include <chrono>
#include <condition_variable>
#include <mutex>
#include <thread>

#include "boostvm-decl.hh"
#include "boostenvbigint-decl.hh"

namespace mozart { namespace boostenv {

//////////////////////
// BoostEnvironment //
//////////////////////

class BoostEnvironment: public VirtualMachineEnvironment {
private:
  using BootLoader = std::function<bool(VM vm, const std::string& url,
                                        UnstableNode& result)>;
  using VMStarter = std::function<bool(VM vm, std::unique_ptr<std::string> app, bool isURL)>;

  static const VMIdentifier InitialVMIdentifier = 1;

public:
  static BoostEnvironment& forVM(VM vm) {
    return static_cast<BoostEnvironment&>(vm->getEnvironment());
  }

public:
  inline
  BoostEnvironment(const VMStarter& vmStarter);

  inline
  ~BoostEnvironment();

// VM Management
// All public functions may be called by any thread!

public:
  inline
  VMIdentifier addVM(VMIdentifier parent,
                     std::unique_ptr<std::string>&& app, bool isURL,
                     VirtualMachineOptions options);

  VMIdentifier addInitialVM(const std::string& appURL,
                            VirtualMachineOptions options) {
    std::unique_ptr<std::string> app(new std::string(appURL));
    return addVM(InitialVMIdentifier, std::move(app), true, options);
  }

  inline
  VMIdentifier checkValidIdentifier(VM vm, RichNode identifier);

  inline
  bool findVM(VMIdentifier identifier,
              std::function<void(BoostVM&)> onSuccess);

  inline
  UnstableNode listVMs(VM vm);

  void killVM(VM vm, nativeint exitCode, const std::string& reason) {
    killVM(BoostVM::forVM(vm).identifier, exitCode, reason);
  }

  inline
  void killVM(VMIdentifier identifier, nativeint exitCode,
              const std::string& reason);

  inline
  void removeTerminatedVM(VMIdentifier identifier, nativeint exitCode,
                          IOWorkGuard* work);

  // Executes callback on behalf of the target VM if it is still alive.
  inline
  bool postVMEvent(VMIdentifier identifier,
                   std::function<void(BoostVM&)> callback) {
     return findVM(identifier, [&callback] (BoostVM& boostVM) {
       boostVM.postVMEvent(callback);
     });
   }

// Run and preemption

public:
  inline
  int runIO();

// Time slices
//
// A thread of its own ends a time slice every millisecond, while a VM runs
// Oz code.  It only touches the counter of VirtualMachineEnvironment: each
// VM reads it, so this thread never refers to a VM.

public:
  // Held by a VM thread during each VirtualMachine::run()
  class VMRunScope {
  public:
    explicit VMRunScope(BoostEnvironment& env): _env(env) {
      _env.enterVMRun();
    }
    ~VMRunScope() {
      _env.leaveVMRun();
    }
    VMRunScope(const VMRunScope&) = delete;
    VMRunScope& operator=(const VMRunScope&) = delete;
  private:
    BoostEnvironment& _env;
  };

  void onTimeSliceEnd(VM vm) {
    vm->setReferenceTime(getReferenceTime());
  }

private:
  inline
  void enterVMRun();

  inline
  void leaveVMRun();

  inline
  void runTicker();

  std::atomic<unsigned int> _runningVMs{0};
  std::mutex _tickerMutex;
  std::condition_variable _tickerCondition;
  bool _tickerStopRequested = false;
  std::thread _ticker;

// Time
public:
  // The reference time is in milliseconds since the Unix epoch, which is
  // also the epoch of std::chrono::system_clock.

  static std::int64_t getReferenceTime() {
    return std::chrono::duration_cast<std::chrono::milliseconds>(
      std::chrono::system_clock::now().time_since_epoch()).count();
  }

  static std::chrono::system_clock::time_point referenceTimeToTimePoint(
      std::int64_t time) {
    return std::chrono::system_clock::time_point(
      std::chrono::milliseconds(time));
  }

  std::int64_t getProcessUserTime() {
    return getProcessTime<boost::chrono::process_user_cpu_clock>();
  }

  std::int64_t getProcessSystemTime() {
    return getProcessTime<boost::chrono::process_system_cpu_clock>();
  }

private:
  template <typename Clock>
  static std::int64_t getProcessTime() {
    return boost::chrono::duration_cast<boost::chrono::milliseconds>(
      Clock::now().time_since_epoch()).count();
  }

// UUID generation

public:
  UUID genUUID(VM vm) {
    return BoostVM::forVM(vm).genUUID();
  }

// BigInt

public:
  std::shared_ptr<BigIntImplem> newBigIntImplem(VM vm, nativeint value) {
    return BoostBigInt::make_shared_ptr(value);
  }

  std::shared_ptr<BigIntImplem> newBigIntImplem(VM vm, double value) {
    return BoostBigInt::make_shared_ptr(value);
  }

  std::shared_ptr<BigIntImplem> newBigIntImplem(VM vm, const std::string& value) {
    return BoostBigInt::make_shared_ptr(value);
  }

// VM Port

public:
  inline
  void sendOnVMPort(VM from, VMIdentifier to, RichNode value);

// GC

public:
  inline
  void withSecondMemoryManager(const std::function<void(MemoryManager&)>& doGC);

  void gCollect(GC gc) {
    BoostVM::forVM(gc->vm).gCollect(gc);
  }

// Unsafe process-wide operations

public:
  inline
  void withProtectedEnvironmentVariables(const std::function<void()>& operation);

// VMs
private:
  std::forward_list<BoostVM> _vms;
  boost::mutex _vmsMutex;
  std::atomic_int _nextVMIdentifier;
  std::atomic_int _exitCode;
  boost::mutex _gcMutex;

// Bootstrap
public:
  const BootLoader bootLoader;
  const VMStarter vmStarter;

// Unsafe process-wide operations
private:
  boost::mutex _environmentVariablesMutex;

// ASIO service
public:
  boost::asio::io_context io_context;
};

///////////////
// Utilities //
///////////////

template <typename T>
inline
void MOZART_NORETURN raiseOSError(VM vm, const char* function,
                                  nativeint errnum, T&& message);

inline
void MOZART_NORETURN raiseOSError(VM vm, const char* function, int errnum);

inline
void MOZART_NORETURN raiseLastOSError(VM vm, const char* function);

inline
void MOZART_NORETURN raiseOSError(VM vm, const char* function,
                                  boost::system::error_code& ec);

inline
void MOZART_NORETURN raiseOSError(VM vm, const char* function,
                                  const boost::system::system_error& error);

} }

#endif // MOZART_BOOSTENV_DECL_H
